// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import Testing
@testable import HeyBudsKit

// Explicit release check. Only reads public GitHub metadata, without a device.
@Test(.enabled(if: ProcessInfo.processInfo.environment["HELPER_LIVE_PROFILES"] == "1"))
func liveReleaseProfiles() async throws {
    for product in SetupProduct.allCases {
        try await product.check()
        print("Matched \(product.title) \(product.version) from \(product.projectURL.absoluteString)")
    }
}
