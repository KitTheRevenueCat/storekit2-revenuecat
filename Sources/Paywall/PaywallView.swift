import SwiftUI
import RevenueCat

/// Production paywall. Loads offerings from RevenueCat, handles purchase state.
/// Drop into any NavigationStack or sheet.
struct PaywallView: View {
    @StateObject private var vm = PaywallViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                
                // Hero
                VStack(spacing: 12) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 48))
                        .foregroundStyle(.yellow)
                    
                    Text("Go Pro")
                        .font(.largeTitle.bold())
                    
                    Text("Unlock everything. Cancel anytime.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)
                .padding(.bottom, 32)
                
                // Feature list
                FeatureListView()
                    .padding(.horizontal, 24)
                    .padding(.bottom, 32)
                
                // Plan selector
                if vm.isLoading {
                    ProgressView()
                        .padding(.vertical, 40)
                } else {
                    VStack(spacing: 12) {
                        ForEach(vm.packages, id: \.identifier) { package in
                            PlanOptionView(
                                package: package,
                                isSelected: vm.selectedPackage?.identifier == package.identifier,
                                onSelect: { vm.selectedPackage = package }
                            )
                        }
                    }
                    .padding(.horizontal, 24)
                }
                
                Spacer(minLength: 24)
                
                // CTA
                VStack(spacing: 8) {
                    Button {
                        Task { await vm.purchase(dismiss: dismiss) }
                    } label: {
                        Group {
                            if vm.isPurchasing {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text(vm.ctaTitle)
                                    .fontWeight(.semibold)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(vm.isPurchasing || vm.selectedPackage == nil)
                    .padding(.horizontal, 24)
                    
                    if let trial = vm.trialDescription {
                        Text(trial)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.bottom, 16)
                
                // Restore
                Button("Restore Purchase") {
                    Task { await vm.restore(dismiss: dismiss) }
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.bottom, 32)
                
                // Error
                if let error = vm.error {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 16)
                }
            }
        }
        .task { await vm.load() }
    }
}

// MARK: - Feature List

private struct FeatureListView: View {
    private let features = [
        ("checkmark.circle.fill", "Unlimited access to all features"),
        ("arrow.triangle.2.circlepath", "Syncs across all your devices"),
        ("lock.shield.fill", "No ads, ever"),
        ("person.crop.circle.fill.badge.checkmark", "Priority support"),
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(features, id: \.0) { icon, text in
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .foregroundStyle(.green)
                        .frame(width: 24)
                    Text(text)
                        .font(.subheadline)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Plan Option

private struct PlanOptionView: View {
    let package: Package
    let isSelected: Bool
    let onSelect: () -> Void
    
    private var isAnnual: Bool {
        package.packageType == .annual
    }
    
    var body: some View {
        Button(action: onSelect) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(package.storeProduct.localizedTitle)
                            .fontWeight(.medium)
                        if isAnnual {
                            Text("BEST VALUE")
                                .font(.caption2.bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.yellow.opacity(0.2))
                                .foregroundStyle(.orange)
                                .clipShape(Capsule())
                        }
                    }
                    Text(package.storeProduct.localizedDescription)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(package.localizedPriceString)
                    .fontWeight(.semibold)
            }
            .padding(16)
            .background(isSelected ? Color.accentColor.opacity(0.1) : Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.accentColor : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}
