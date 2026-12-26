#!/usr/bin/env python3
"""Check a HeySound Helper disk image or the local app and its disk image."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import subprocess
import tempfile

from disk_image import mounted

ROOT = Path(__file__).resolve().parents[1]
APP = 'HeySound Helper.app'
DMG = 'HeySoundHelper-arm64.dmg'
EXECUTABLE = 'HeyBudsHelper'
IDENTIFIER = 'local.heybuds.helper'


def manifest():
    info = plistlib.loads((ROOT / 'Info.plist').read_bytes())
    identity = (ROOT / 'Sources/HeyBudsKit/AppIdentity.swift').read_text()
    for field, key in [('helperVersion', 'CFBundleShortVersionString'),
                       ('helperBuild', 'CFBundleVersion'), ('helperID', 'CFBundleIdentifier')]:
        values = re.findall(r'\bstatic\s+let\s+' + field + r'\s*=\s*"([^"]+)"', identity)
        assert values == [info[key]], f'{field} differs from Info.plist'
    assert info['CFBundleName'] == info['CFBundleDisplayName'] == Path(APP).stem
    assert info['CFBundleExecutable'] == EXECUTABLE and info['CFBundleIdentifier'] == IDENTIFIER
    assert info['CFBundlePackageType'] == 'APPL' and info['HeyBudsSetupVersion'] == 1
    assert info['LSMinimumSystemVersion'] == '26.0'
    assert info['CFBundleIconName'] == 'HeyBuds' and info['CFBundleIconFile'] == 'HeyBuds.icns'
    assert {k for k in info if k.endswith('UsageDescription')} == {'NSBluetoothAlwaysUsageDescription'}
    assert info['CFBundleName'] in info['NSBluetoothAlwaysUsageDescription']
    assert 'LSUIElement' not in info and not any(k.startswith('SU') for k in info)
    return info


def entries(app):
    assert app.is_dir() and not app.is_symlink(), app
    files = {}
    for path in app.rglob('*'):
        assert not path.is_symlink(), f'Unexpected symlink in Helper: {path}'
        if not path.is_dir():
            assert path.is_file(), path
            files[path.relative_to(app).as_posix()] = path
    return files


def check_icon(resources, layered):
    icon = (resources / 'HeyBuds.icns').read_bytes()
    assert icon[:4] == b'icns' and int.from_bytes(icon[4:8], 'big') == len(icon) > 8
    if not layered:
        return
    catalog = json.loads(subprocess.check_output(['xcrun', 'assetutil', '--info', resources / 'Assets.car']))
    stacks = [entry for entry in catalog if entry.get('AssetType') == 'IconImageStack'
              and entry.get('Name') == 'HeyBuds' and entry.get('LayerCount', 0) >= 2]
    appearances = {item.get('Appearance', '') for item in stacks}
    assert {'NSAppearanceNameAqua', 'NSAppearanceNameDarkAqua', 'ISAppearanceTintable'} <= appearances, appearances
    print('Layered HeyBuds icon:', sorted(appearances), 'layers:', [item['LayerCount'] for item in stacks])


def check_app(app, info):
    files = entries(app)
    resources = app / 'Contents/Resources'
    bundle = resources / 'HeyBuds_HeyBudsProtocol.bundle'
    metadata = plistlib.loads((bundle / 'Contents/Info.plist').read_bytes())
    assert metadata['CFBundleIdentifier'] == 'heybuds.HeyBudsProtocol.resources', 'Unexpected device catalog identity'
    assert metadata['CFBundleName'] == bundle.stem and metadata['CFBundlePackageType'] == 'BNDL'
    actual = plistlib.loads((app / 'Contents/Info.plist').read_bytes())
    expected = info.copy()
    allowed = {
        'Contents/Info.plist', f'Contents/MacOS/{EXECUTABLE}', 'Contents/_CodeSignature/CodeResources',
        'Contents/Resources/HeyBuds.icns',
        'Contents/Resources/HeyBuds_HeyBudsProtocol.bundle/Contents/Info.plist',
    }
    check_icon(resources, 'CFBundleIconName' in actual)
    if 'CFBundleIconName' in actual:
        allowed.add('Contents/Resources/Assets.car')
    else:
        assert os.environ.get('HEYSOUND_REQUIRE_NATIVE_ICON') != '1', 'Native layered icon required'
        expected.pop('CFBundleIconName')
    assert actual == expected, 'App metadata differs from Info.plist'
    catalogs = sorted((ROOT / 'Sources/HeyBudsProtocol/Resources').glob('*.json'))
    assert catalogs, 'Missing source catalogs'
    for source in catalogs:
        path = bundle / 'Contents/Resources' / source.name
        compact = json.dumps(json.loads(source.read_bytes()), ensure_ascii=False, separators=(',', ':')) + '\n'
        assert path.read_bytes() == compact.encode(), source.name
        allowed.add(path.relative_to(app).as_posix())
    licenses = sorted((ROOT / 'Licenses').glob('*.txt'))
    assert licenses, 'Missing third-party licenses'
    for source in [ROOT / 'LICENSE', ROOT / 'THIRD_PARTY_NOTICES.md', *licenses]:
        path = resources / source.relative_to(ROOT)
        assert path.read_bytes() == source.read_bytes(), source.name
        allowed.add(path.relative_to(app).as_posix())
    assert set(files) == allowed, f'Unexpected app contents: {set(files) ^ allowed}'
    binary = app / 'Contents/MacOS' / EXECUTABLE
    assert binary.stat().st_mode & 0o111
    assert 'Sparkle' not in subprocess.check_output(['otool', '-L', binary], text=True)
    assert subprocess.check_output(['lipo', '-archs', binary], text=True).strip() == 'arm64'
    metadata = subprocess.check_output(['xcrun', 'vtool', '-show-build', binary], text=True)
    minimum = re.escape(info['LSMinimumSystemVersion'])
    assert re.search(r'^\s*minos ' + minimum + r'\s*$', metadata, re.MULTILINE), 'Wrong deployment target'
    sdk = re.search(r'^\s*sdk ([\d.]+)\s*$', metadata, re.MULTILINE)
    assert sdk and tuple(map(int, sdk.group(1).split('.'))) >= (26, 0), 'Linked SDK predates macOS 26'
    subprocess.run(['codesign', '--verify', '--deep', '--strict', app], check=True)
    signature = subprocess.check_output(['codesign', '--display', '--verbose=2', app],
                                        stderr=subprocess.STDOUT, text=True)
    assert f'Identifier={IDENTIFIER}' in signature.splitlines(), 'Unexpected signing identifier'
    return files


def audit(image, app=None, sha256=None):
    info = manifest()
    digest = hashlib.sha256(image.read_bytes()).hexdigest()
    if sha256 is not None:
        assert digest == sha256.lower(), f'SHA-256 mismatch for {image.name}'
    subprocess.run(['hdiutil', 'verify', '-quiet', image], check=True)
    with mounted(image) as volume:
        assert {p.name for p in volume.iterdir()} == {APP, 'Applications'}, 'Unexpected installer contents'
        assert (volume / 'Applications').is_symlink() and os.readlink(volume / 'Applications') == '/Applications'
        packaged = check_app(volume / APP, info)
        if app is not None:
            local = entries(app)
            assert local.keys() == packaged.keys(), 'DMG contains extra or missing application files'
            for name, path in local.items():
                assert packaged[name].read_bytes() == path.read_bytes(), name
                assert bool(packaged[name].stat().st_mode & 0o111) == bool(path.stat().st_mode & 0o111), name
            subprocess.run(['codesign', '--verify', '--deep', '--strict', app], check=True)
    print(f"Verified HeySound Helper {info['CFBundleShortVersionString']} build {info['CFBundleVersion']}, "
          f"{len(packaged)} files, {image.stat().st_size} DMG bytes.")
    print(digest, image.name, sep='  ')


def install(stage, dist):
    # All moves are on one filesystem. Save previous images as well as apps,
    # and restore the original set if any rename fails.
    if stage.parent != dist or not stage.name.startswith('.HeySoundHelper-build.'):
        raise ValueError('Expected the build staging directory under dist')
    names = (APP, DMG)
    backups = dist / 'backups'
    backups.mkdir(exist_ok=True)
    saved = []
    installed = []
    try:
        if any((dist / name).exists() for name in names):
            backup = Path(tempfile.mkdtemp(dir=backups, prefix='previous-'))
            for name in names:
                if (dist / name).exists():
                    (dist / name).rename(backup / name)
                    saved.append(name)
        for name in names:
            (stage / name).rename(dist / name)
            installed.append(name)
    except BaseException:
        for name in reversed(installed):
            (dist / name).rename(stage / name)
        for name in reversed(saved):
            (backup / name).rename(dist / name)
        raise
    print('Built HeySound Helper and its disk image in', dist)


def main():
    if not __debug__:
        raise RuntimeError('Run the audit with Python assertions enabled')
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--install-stage', type=Path, help=argparse.SUPPRESS)
    mode.add_argument('--image', type=Path, help='Verify this DMG independently of local builds')
    parser.add_argument('--sha256', help='Require this SHA-256 digest for the DMG')
    args = parser.parse_args()
    if args.image:
        audit(args.image, sha256=args.sha256)
        return
    dist = ROOT / 'dist'
    source = args.install_stage.resolve() if args.install_stage else dist
    audit(source / DMG, source / APP, args.sha256)
    if args.install_stage:
        install(source, dist)


if __name__ == '__main__':
    main()
