import Foundation
import RevenueCat

/// Lightweight entitlement gate. Use this wherever you need to check access.
/// Designed to be called frequently — RevenueCat caches aggressively.
struct EntitlementChecker {
    
    private let entitlementID: String
    
    init(entitlementID: String = "pro") {
        self.entitlementID = entitlementID
    }
    
    // MARK: - Synchronous (from cache)
    
    /// Instant check from cache. May be slightly stale. Use for UI gating.
    var isActiveFromCache: Bool {
        Purchases.shared.cachedCustomerInfo?.entitlements[entitlementID]?.isActive == true
    }
    
    // MARK: - Async (network verified)
    
    /// Network-verified check. Use before unlocking gated content or features.
    func isActive() async -> Bool {
        do {
            let info = try await Purchases.shared.customerInfo()
            return info.entitlements[entitlementID]?.isActive == true
        } catch {
            // Don't lock out users on network failure — log it, fail open for existing access
            print("[EntitlementChecker] Network error, using cache: \(error)")
            return isActiveFromCache
        }
    }
    
    /// Returns full entitlement info for period type, expiration, etc.
    func entitlementInfo() async -> EntitlementInfo? {
        do {
            let info = try await Purchases.shared.customerInfo()
            return info.entitlements[entitlementID]
        } catch {
            return Purchases.shared.cachedCustomerInfo?.entitlements[entitlementID]
        }
    }
    
    // MARK: - Common Checks
    
    /// True if user is in a free trial period.
    func isInTrial() async -> Bool {
        await entitlementInfo()?.periodType == .trial
    }
    
    /// Returns expiration date if subscription is set to cancel (not renew).
    func expirationDate() async -> Date? {
        guard let info = await entitlementInfo() else { return nil }
        return info.willRenew ? nil : info.expirationDate
    }
}

// MARK: - SwiftUI View Modifier

import SwiftUI

/// Wraps a view with a paywall gate. Shows content only when entitlement is active.
struct EntitlementGate<Content: View, Fallback: View>: View {
    let entitlementID: String
    @ViewBuilder let content: () -> Content
    @ViewBuilder let fallback: () -> Fallback
    
    @State private var isActive = false
    @State private var checked = false
    
    var body: some View {
        Group {
            if !checked {
                ProgressView()
            } else if isActive {
                content()
            } else {
                fallback()
            }
        }
        .task {
            isActive = await EntitlementChecker(entitlementID: entitlementID).isActive()
            checked = true
        }
    }
}

// Usage:
// EntitlementGate(entitlementID: "pro") {
//     ProFeatureView()
// } fallback: {
//     PaywallView()
// }
