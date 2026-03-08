# The 7 StoreKit 2 + RevenueCat Gotchas

These are the things that will cost you hours if you don't know them upfront.

---

## 1. Sandbox receipts expire fast

Sandbox transactions expire in ~5 minutes. If you test a purchase, come back later, and the entitlement looks gone — that's why.

**Fix:** Sign out of the sandbox account in Settings → App Store → Sandbox Account, then sign back in. Or just re-run the purchase.

---

## 2. `customerInfo` vs `cachedCustomerInfo`

`Purchases.shared.customerInfo()` → async, hits the network  
`Purchases.shared.cachedCustomerInfo` → sync, instant, may be stale

**Rule:** Use the cached version for UI display (fast). Use the async version before granting access to content (accurate).

```swift
// Fast — for showing UI state
let isPro = Purchases.shared.cachedCustomerInfo?.entitlements["pro"]?.isActive == true

// Accurate — before unlocking
let isPro = try await Purchases.shared.customerInfo().entitlements["pro"]?.isActive == true
```

---

## 3. Free trials ARE active entitlements

During a free trial, `entitlement.isActive == true`. Don't assume `isActive` means paid.

```swift
let info = try await Purchases.shared.customerInfo()
let entitlement = info.entitlements["pro"]

if entitlement?.isActive == true {
    if entitlement?.periodType == .trial {
        // Show "trial expires in X days" UI
    } else {
        // Full subscriber
    }
}
```

---

## 4. User cancellation is not an error

When a user dismisses the App Store payment sheet, RevenueCat returns `userCancelled: true` — not an error. Don't show an error alert.

```swift
let result = try await Purchases.shared.purchase(package: package)
if result.userCancelled {
    // Just close the paywall. No error.
    return
}
```

---

## 5. Entitlement IDs are case-sensitive

`"pro"` ≠ `"Pro"` ≠ `"PRO"`. Whatever you set in the RevenueCat dashboard is what you use in code. Pick a convention and stick to it.

---

## 6. The delegate fires on a background thread

`PurchasesDelegate.purchases(_:receivedUpdated:)` can come in on any thread. Always dispatch UI updates to main:

```swift
func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
    Task { @MainActor in
        self.customerInfo = customerInfo  // safe
    }
}
```

---

## 7. Don't call `configure` more than once

Calling `Purchases.configure(withAPIKey:)` multiple times creates multiple instances and produces undefined behavior. Do it once in `AppDelegate` or `@main App.init()`, never conditionally.

If you need to change the user ID after login, use:
```swift
Purchases.shared.logIn("user-id") { customerInfo, created, error in ... }
```

---

*Found another one? Open an issue. That's how this doc stays current.*
