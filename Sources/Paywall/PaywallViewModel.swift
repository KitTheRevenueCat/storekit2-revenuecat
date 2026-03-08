import Foundation
import RevenueCat
import SwiftUI

@MainActor
final class PaywallViewModel: ObservableObject {
    
    @Published var packages: [Package] = []
    @Published var selectedPackage: Package?
    @Published var isLoading = false
    @Published var isPurchasing = false
    @Published var error: String?
    
    var ctaTitle: String {
        guard let pkg = selectedPackage else { return "Select a Plan" }
        if let trial = pkg.storeProduct.introductoryDiscount,
           trial.paymentMode == .freeTrial {
            let days = trial.subscriptionPeriod.value
            return "Start \(days)-Day Free Trial"
        }
        return "Subscribe — \(pkg.localizedPriceString)"
    }
    
    var trialDescription: String? {
        guard let pkg = selectedPackage,
              let trial = pkg.storeProduct.introductoryDiscount,
              trial.paymentMode == .freeTrial else { return nil }
        let days = trial.subscriptionPeriod.value
        return "\(days) days free, then \(pkg.localizedPriceString). Cancel anytime."
    }
    
    // MARK: - Load
    
    func load() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let offerings = try await Purchases.shared.offerings()
            guard let current = offerings.current else { return }
            
            // Sort: annual first, then monthly, then rest
            packages = current.availablePackages.sorted { a, b in
                let order: [PackageType] = [.annual, .monthly, .weekly, .custom]
                let ai = order.firstIndex(of: a.packageType) ?? 99
                let bi = order.firstIndex(of: b.packageType) ?? 99
                return ai < bi
            }
            
            // Pre-select annual if available, else first
            selectedPackage = packages.first(where: { $0.packageType == .annual }) ?? packages.first
            
        } catch {
            self.error = "Couldn't load plans. Check your connection and try again."
        }
    }
    
    // MARK: - Purchase
    
    func purchase(dismiss: DismissAction) async {
        guard let package = selectedPackage else { return }
        
        isPurchasing = true
        error = nil
        defer { isPurchasing = false }
        
        do {
            let result = try await Purchases.shared.purchase(package: package)
            
            if result.userCancelled { return }
            
            if result.customerInfo.entitlements["pro"]?.isActive == true {
                dismiss()
            } else {
                error = "Purchase completed but entitlement isn't active yet. Try restoring."
            }
        } catch {
            self.error = error.localizedDescription
        }
    }
    
    // MARK: - Restore
    
    func restore(dismiss: DismissAction) async {
        isPurchasing = true
        error = nil
        defer { isPurchasing = false }
        
        do {
            let info = try await Purchases.shared.restorePurchases()
            if info.entitlements["pro"]?.isActive == true {
                dismiss()
            } else {
                error = "No active subscription found for this Apple ID."
            }
        } catch {
            self.error = error.localizedDescription
        }
    }
}
