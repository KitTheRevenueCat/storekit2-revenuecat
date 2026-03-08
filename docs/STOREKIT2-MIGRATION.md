# Migrating from StoreKit 1 to StoreKit 2 with RevenueCat

The good news: if you're using RevenueCat, you don't need to rewrite much.
RevenueCat's SDK handles the SK2 observer migration for you.

---

## What Changes (and What Doesn't)

| SK1 API | SK2 Equivalent | With RevenueCat |
|---------|---------------|-----------------|
| `SKPaymentQueue` | `Transaction.updates` | Not needed — RC handles it |
| `SKPaymentTransactionObserver` | None — use async/await | Not needed |
| `SKProduct` | `Product` | Use `Package.storeProduct` |
| `SKPayment` | `Product.purchase()` | Use `Purchases.shared.purchase(package:)` |
| `SKReceiptRefreshRequest` | Not needed in SK2 | Not needed |
| Receipt validation | Transaction verification | RC handles server-side |

---

## Step 1: Update RevenueCat SDK

Make sure you're on `purchases-ios` v5+. SK2 support is stable from v4, but v5 adds full async/await and better SK2 internals.

```swift
// Package.swift
.package(url: "https://github.com/RevenueCat/purchases-ios", from: "5.0.0")
```

---

## Step 2: Remove the SK1 Observer

Delete (or comment out) anything that looks like this:

```swift
// ❌ Remove
SKPaymentQueue.default().add(self)  
class AppDelegate: SKPaymentTransactionObserver { ... }
func paymentQueue(_ queue: SKPaymentQueue, updatedTransactions: [SKPaymentTransaction]) { ... }
```

RevenueCat registers its own observer. Having two observers causes duplicate processing.

---

## Step 3: Remove Manual Receipt Fetching

```swift
// ❌ Remove
Bundle.main.appStoreReceiptURL
SKReceiptRefreshRequest().start()
```

SK2 doesn't use receipt files. RevenueCat handles all validation server-side.

---

## Step 4: Replace SKProduct References

If you're loading products directly:

```swift
// ❌ SK1
let request = SKProductsRequest(productIdentifiers: ["com.app.pro"])
request.delegate = self
request.start()

// ✅ SK2 with RevenueCat
let offerings = try await Purchases.shared.offerings()
let packages = offerings.current?.availablePackages ?? []
```

The `Package` object gives you `package.storeProduct` which wraps `StoreKit.Product` — you have access to everything you had with `SKProduct` and more.

---

## Step 5: Replace the Purchase Flow

```swift
// ❌ SK1
SKPaymentQueue.default().add(SKPayment(product: skProduct))
// ... handle in paymentQueue(_:updatedTransactions:)

// ✅ SK2 with RevenueCat
let result = try await Purchases.shared.purchase(package: package)
if !result.userCancelled {
    let isPro = result.customerInfo.entitlements["pro"]?.isActive == true
}
```

One call. One result. No delegate maze.

---

## Step 6: Test in Sandbox

SK2 sandbox behavior differs from SK1:
- Transactions are verified locally (no server round-trip for initial check)
- Renewals happen every few minutes in sandbox (configurable in Xcode StoreKit config)
- Use the StoreKit Transaction Manager in Xcode to inspect and refund test transactions

---

## Common Migration Issues

**"My existing subscribers lost access after migration"**  
Not a RevenueCat issue — RC migrates subscriber history. Check that your entitlement IDs match exactly between old and new code.

**"Purchases aren't completing in sandbox"**  
Make sure you removed the old `SKPaymentQueue` observer. Double-observers cause transactions to get stuck.

**"I'm getting `StoreKitError.notEntitled`"**  
You may be checking SK2 transactions directly instead of going through RevenueCat. Always use `Purchases.shared.customerInfo()` — not raw `Transaction` objects.

---

*Questions? RevenueCat's Discord is genuinely helpful: https://discord.gg/revenuecat*
