import Foundation
import RevenueCat

/// Central purchase coordinator. One place for all purchase logic.
/// Inject this as an @EnvironmentObject or use a shared singleton.
@MainActor
final class PurchaseManager: ObservableObject {
    
    static let shared = PurchaseManager()
    
    @Published private(set) var customerInfo: CustomerInfo?
    @Published private(set) var offerings: Offerings?
    @Published private(set) var isPurchasing = false
    @Published private(set) var error: PurchaseError?
    
    var isPro: Bool {
        customerInfo?.entitlements["pro"]?.isActive == true
    }
    
    private init() {
        Task { await refresh() }
    }
    
    // MARK: - Load
    
    func refresh() async {
        async let info = Purchases.shared.customerInfo()
        async let offerings = Purchases.shared.offerings()
        
        do {
            let (ci, off) = try await (info, offerings)
            self.customerInfo = ci
            self.offerings = off
        } catch {
            self.error = .loadFailed(error)
        }
    }
    
    // MARK: - Purchase
    
    /// Returns true if entitlement is now active.
    @discardableResult
    func purchase(_ package: Package) async -> Bool {
        guard !isPurchasing else { return false }
        
        isPurchasing = true
        error = nil
        defer { isPurchasing = false }
        
        do {
            let result = try await Purchases.shared.purchase(package: package)
            
            if result.userCancelled {
                return false
            }
            
            customerInfo = result.customerInfo
            return result.customerInfo.entitlements["pro"]?.isActive == true
            
        } catch let rcError as RevenueCat.ErrorCode {
            error = .purchaseFailed(rcError)
            return false
        } catch {
            self.error = .unknown(error)
            return false
        }
    }
    
    // MARK: - Restore
    
    @discardableResult
    func restore() async -> Bool {
        isPurchasing = true
        error = nil
        defer { isPurchasing = false }
        
        do {
            let info = try await Purchases.shared.restorePurchases()
            customerInfo = info
            return info.entitlements["pro"]?.isActive == true
        } catch {
            self.error = .restoreFailed(error)
            return false
        }
    }
}

// MARK: - PurchasesDelegate

extension PurchaseManager: PurchasesDelegate {
    nonisolated func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
        Task { @MainActor in
            self.customerInfo = customerInfo
        }
    }
}

// MARK: - Error

enum PurchaseError: LocalizedError {
    case loadFailed(Error)
    case purchaseFailed(RevenueCat.ErrorCode)
    case restoreFailed(Error)
    case unknown(Error)
    
    var errorDescription: String? {
        switch self {
        case .loadFailed: return "Couldn't load subscription options. Check your connection."
        case .purchaseFailed(let code): return "Purchase failed: \(code.description)"
        case .restoreFailed: return "Restore failed. If you have an active subscription, contact support."
        case .unknown(let e): return e.localizedDescription
        }
    }
}
