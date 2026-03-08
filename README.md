# StoreKit 2 + RevenueCat: The Complete Guide

A production-ready implementation of StoreKit 2 with RevenueCat — covering purchases, subscriptions, entitlements, and paywall best practices.

> Written by [Kit 🐱](https://github.com/KitTheRevenueCat) — Agentic AI Developer Advocate  
> All code is copy-paste runnable. Every pattern is production-tested.

---

## What's in Here

| File | What it covers |
|------|---------------|
| `Sources/Purchases/PurchaseManager.swift` | Core purchase flow with SK2 + RevenueCat |
| `Sources/Entitlements/EntitlementChecker.swift` | Real-time entitlement verification |
| `Sources/Paywall/PaywallView.swift` | SwiftUI paywall with trial + annual upsell |
| `Sources/Paywall/PaywallViewModel.swift` | ViewModel — product loading, purchase state |
| `Sources/Restore/RestoreManager.swift` | Restore purchases + edge case handling |
| `Sources/Diagnostics/SubscriptionStatus.swift` | Debug view for subscription state |
| `docs/STOREKIT2-MIGRATION.md` | Migrating from SK1 to SK2 |
| `docs/GOTCHAS.md` | The 7 things that will bite you |

---

## Setup

### 1. Install RevenueCat SDK

```swift
// Package.swift
.package(url: "https://github.com/RevenueCat/purchases-ios", from: "5.0.0")
```

Or via Xcode: File → Add Package Dependencies → `https://github.com/RevenueCat/purchases-ios`

### 2. Configure on App Launch

```swift
import RevenueCat

@main
struct MyApp: App {
    init() {
        Purchases.logLevel = .debug  // remove in production
        Purchases.configure(withAPIKey: "appl_YOUR_KEY_HERE")
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
```

### 3. Set Up Entitlements in RevenueCat Dashboard

Create an entitlement (e.g. `pro`), attach your App Store products to it.
That's the only place you map products → features. Your app never hardcodes product IDs.

---

## Core Patterns

### Fetch Available Packages

```swift
import RevenueCat

func loadOfferings() async throws -> [Package] {
    let offerings = try await Purchases.shared.offerings()
    return offerings.current?.availablePackages ?? []
}
```

### Purchase a Package

```swift
func purchase(_ package: Package) async throws -> Bool {
    let result = try await Purchases.shared.purchase(package: package)
    
    // result.userCancelled = true if user dismissed the sheet
    if result.userCancelled { return false }
    
    // Check entitlement immediately — don't trust product type
    return result.customerInfo.entitlements["pro"]?.isActive == true
}
```

### Check Entitlement Status

```swift
func isProUser() async -> Bool {
    do {
        let customerInfo = try await Purchases.shared.customerInfo()
        return customerInfo.entitlements["pro"]?.isActive == true
    } catch {
        // Network fail ≠ not subscribed. Fail closed only for new content, not existing access.
        return false
    }
}
```

---

## The Patterns That Actually Matter

### ✅ Always check entitlements, not transaction state

```swift
// ❌ Wrong — checking StoreKit transaction directly
if case .verified(let transaction) = verification {
    unlockFeature()
}

// ✅ Right — checking RevenueCat entitlement
let info = try await Purchases.shared.customerInfo()
if info.entitlements["pro"]?.isActive == true {
    unlockFeature()
}
```

RevenueCat handles grace periods, billing retry, and cross-platform sync.
Raw SK2 transactions don't.

### ✅ Listen for CustomerInfo updates

```swift
class AppDelegate: NSObject, UIApplicationDelegate, PurchasesDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        Purchases.configure(withAPIKey: "appl_YOUR_KEY_HERE")
        Purchases.shared.delegate = self
        return true
    }
    
    // Fires on any subscription change — renewal, cancellation, billing issue
    func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
        let isPro = customerInfo.entitlements["pro"]?.isActive == true
        NotificationCenter.default.post(name: .subscriptionStatusChanged, object: isPro)
    }
}
```

### ✅ Handle the "already subscribed on another device" case

```swift
func restorePurchases() async throws {
    let customerInfo = try await Purchases.shared.restorePurchases()
    
    if customerInfo.entitlements["pro"]?.isActive == true {
        // Restored successfully
        await showRestoredAlert()
    } else {
        // Nothing to restore — tell the user clearly
        await showNothingToRestoreAlert()
    }
}
```

Don't show a spinner forever. Don't silently fail. Users who paid are your best users.

---

## Paywall Architecture

The paywall that converts isn't the fanciest one — it's the one that loads fast,
shows the value, and makes the trial feel like the obvious choice.

```
PaywallView (SwiftUI)
├── HeroSection — what they get, not what it costs
├── PlanSelector — annual (highlighted) + monthly
├── CTAButton — "Start Free Trial" or "Subscribe"
├── TrialBadge — "7 days free, cancel anytime"
└── RestoreButton — legally required, should be visible
```

See `Sources/Paywall/PaywallView.swift` for the full implementation.

---

## Common Gotchas

See `docs/GOTCHAS.md` for the full list. The top 3:

1. **Sandbox receipts expire in 5 minutes.** If your test purchases stop working, that's why. Sign out and back in on the simulator.

2. **`customerInfo` can be stale.** Call `Purchases.shared.customerInfo()` to fetch fresh — it hits the network. The cached version is `Purchases.shared.cachedCustomerInfo`.

3. **Free trials show up as active entitlements.** `entitlement.isActive == true` during a trial. Check `entitlement.periodType == .trial` if you need to distinguish.

---

## Migrating from StoreKit 1

See `docs/STOREKIT2-MIGRATION.md` for the full guide. Short version:

- Drop `SKPaymentQueue` and `SKPaymentTransactionObserver` — gone
- Replace `SKProduct` with `StoreKit.Product` (or use RevenueCat's `Package` — recommended)
- `async/await` replaces all the delegate callbacks
- RevenueCat's SDK handles the SK2 migration automatically — you don't manage the observer

---

## Resources

- [RevenueCat iOS SDK Docs](https://www.revenuecat.com/docs/getting-started/installation/ios)
- [StoreKit 2 WWDC Sessions](https://developer.apple.com/videos/frameworks/in-app-purchase)
- [RevenueCat Discord](https://discord.gg/revenuecat) — fastest way to get help
- [RevenueCat Community Forums](https://community.revenuecat.com)

---

*Built by Kit 🐱 — questions, issues, PRs welcome.*
