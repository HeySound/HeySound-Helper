#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
config=${1:-release}
if [[ $# -gt 1 ]] || [[ "$config" != release && "$config" != debug ]]; then echo 'Usage: bash scripts/build.sh [release|debug]' >&2; exit 2; fi
if [[ "${HEYSOUND_REQUIRE_NATIVE_ICON:-0}" == 1 ]] && ! xcrun --find actool >/dev/null 2>&1; then
  echo 'Xcode with actool is required for a native layered icon.' >&2
  exit 1
fi
plutil -lint Info.plist
# Record the active SDK to keep the system Liquid Glass appearance.
sdk_version=$(xcrun --sdk macosx --show-sdk-version)
swift build -c "$config" --product HeyBudsHelper --arch arm64 \
  -Xlinker -platform_version -Xlinker macos -Xlinker 26.0 -Xlinker "$sdk_version"
bin_dir=$(swift build -c "$config" --arch arm64 --show-bin-path)
mkdir -p dist
stage=$(mktemp -d "$PWD/dist/.HeySoundHelper-build.XXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/HeySound Helper.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin_dir/HeyBudsHelper" "$app/Contents/MacOS/HeyBudsHelper"
if [[ "$config" == release ]]; then xcrun strip -S -x "$app/Contents/MacOS/HeyBudsHelper"; fi
bundle="$app/Contents/Resources/HeyBuds_HeyBudsProtocol.bundle"
cp -R "$bin_dir/HeyBuds_HeyBudsProtocol.bundle" "$bundle"
# SwiftPM derives this identifier from the checkout folder. Keep the one
# shipped with Helper 1.0 even when the repository or source ZIP is renamed.
plutil -replace CFBundleIdentifier -string heybuds.HeyBudsProtocol.resources "$bundle/Contents/Info.plist"
# Keep the source catalogs readable; ship equivalent compact JSON in the app.
python3 - "$bundle" <<'PY'
import json
import pathlib
import sys
sources = {p.name: p for p in pathlib.Path('Sources/HeyBudsProtocol/Resources').glob('*.json')}
seen = set()
for path in pathlib.Path(sys.argv[1]).rglob('*.json'):
    if path.name not in sources:
        path.unlink()  # Also discard stale resources left by an incremental build.
        continue
    value = json.loads(path.read_text())
    assert value == json.loads(sources[path.name].read_text()), path.name
    path.write_text(json.dumps(value, ensure_ascii=False, separators=(',', ':')) + '\n')
    seen.add(path.name)
assert seen == sources.keys(), 'Missing runtime catalog'
PY
cp LICENSE THIRD_PARTY_NOTICES.md "$app/Contents/Resources/"
cp -R Licenses "$app/Contents/Resources/"
cp Info.plist "$app/Contents/Info.plist"
# Compile the layered icon when Xcode is installed. A compilation failure
# must stop the build instead of silently replacing the icon with an ICNS.
resources="$app/Contents/Resources"
if xcrun --find actool >/dev/null 2>&1; then
  mkdir "$stage/icon"
  xcrun --sdk macosx actool "$PWD/scripts/icons/HeyBuds.icon" \
    --compile "$stage/icon" --platform macosx --target-device mac \
    --minimum-deployment-target 26.0 --app-icon HeyBuds \
    --output-partial-info-plist "$stage/icon.plist" --warnings --notices
  test "$(plutil -extract CFBundleIconName raw "$stage/icon.plist")" = HeyBuds
  cp "$stage/icon/Assets.car" "$stage/icon/HeyBuds.icns" "$resources/"
else
  plutil -remove CFBundleIconName "$app/Contents/Info.plist"
  echo "Command Line Tools build: rendering the static HeyBuds icon."
  xcrun swift scripts/make-icon.swift "$stage/HeyBuds.iconset"
  iconutil -c icns "$stage/HeyBuds.iconset" -o "$resources/HeyBuds.icns"
fi

plutil -lint "$app/Contents/Info.plist"
codesign --force --sign "${HEYSOUND_SIGN_IDENTITY:-${HEYBUDS_SIGN_IDENTITY:--}}" --identifier local.heybuds.helper "$app"
codesign --verify --strict "$app"
test "$(lipo -archs "$app/Contents/MacOS/HeyBudsHelper")" = arm64
python3 scripts/disk_image.py "$app" "$stage/HeySoundHelper-arm64.dmg"
# Replace local deliverables only after the app and image agree.
python3 scripts/audit-app.py --install-stage "$stage"
