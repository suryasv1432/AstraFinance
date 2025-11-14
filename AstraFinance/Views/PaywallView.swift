import SwiftUI
import StoreKit

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var toastManager: ToastManager
    @StateObject private var paywallManager = PaywallManager.shared
    @StateObject private var purchaseManager = PurchaseManager.shared
    
    let userId: String?
    let onPurchaseComplete: (() -> Void)?
    
    @State private var selectedProductId: String?
    @State private var isPurchasing = false
    @State private var purchaseError: String?
    
    private let productIds = [
        "com.suryasv1432.astrafinance.premium.month",
        "com.suryasv1432.astrafinance.premium.year",
        "com.suryasv1432.astrafinance.premium.lifetime"
    ]
    
    private let benefits = [
        "Unlimited AI Insights",
        "Unlimited Budgets",
        "Export Reports",
        "Premium Themes",
        "Cloud Backup & Sync"
    ]
    
    init(userId: String? = nil, onPurchaseComplete: (() -> Void)? = nil) {
        self.userId = userId
        self.onPurchaseComplete = onPurchaseComplete
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    benefitsSection
                    subscriptionCards
                    restoreButton
                    termsSection
                }
                .padding()
            }
            .navigationTitle("Upgrade to Premium")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
            .task {
                await purchaseManager.configure()
            }
            .alert("Purchase Error", isPresented: Binding(
                get: { purchaseError != nil },
                set: { if !$0 { purchaseError = nil } }
            )) {
                Button("OK", role: .cancel) { purchaseError = nil }
            } message: {
                Text(purchaseError ?? "")
            }
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 64))
                .foregroundStyle(.linearGradient(
                    colors: [.blue, .purple],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
            
            Text("Unlock Premium Features")
                .font(.title)
                .fontWeight(.bold)
            
            Text("Get the most out of Astra Finance with unlimited access to all features")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }
    
    // MARK: - Benefits Section
    
    private var benefitsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(benefits, id: \.self) { benefit in
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.title3)
                    
                    Text(benefit)
                        .font(.body)
                    
                    Spacer()
                }
            }
        }
        .padding()
        .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - Subscription Cards
    
    private var subscriptionCards: some View {
        VStack(spacing: 16) {
            // Monthly
            SubscriptionCard(
                title: "Monthly",
                price: priceForProduct("com.suryasv1432.astrafinance.premium.month") ?? "$4.99 / month",
                subtitle: nil,
                isSelected: selectedProductId == "com.suryasv1432.astrafinance.premium.month",
                isBestValue: false,
                action: {
                    selectedProductId = "com.suryasv1432.astrafinance.premium.month"
                    await handlePurchase("com.suryasv1432.astrafinance.premium.month")
                },
                isLoading: isPurchasing && selectedProductId == "com.suryasv1432.astrafinance.premium.month"
            )
            
            // Yearly (Best Value)
            SubscriptionCard(
                title: "Yearly",
                price: priceForProduct("com.suryasv1432.astrafinance.premium.year") ?? "$29.99 / year",
                subtitle: "3-day free trial",
                isSelected: selectedProductId == "com.suryasv1432.astrafinance.premium.year",
                isBestValue: true,
                action: {
                    selectedProductId = "com.suryasv1432.astrafinance.premium.year"
                    await handlePurchase("com.suryasv1432.astrafinance.premium.year")
                },
                isLoading: isPurchasing && selectedProductId == "com.suryasv1432.astrafinance.premium.year"
            )
            
            // Lifetime
            SubscriptionCard(
                title: "Lifetime",
                price: priceForProduct("com.suryasv1432.astrafinance.premium.lifetime") ?? "$49.99",
                subtitle: "One-time payment",
                isSelected: selectedProductId == "com.suryasv1432.astrafinance.premium.lifetime",
                isBestValue: false,
                action: {
                    selectedProductId = "com.suryasv1432.astrafinance.premium.lifetime"
                    await handlePurchase("com.suryasv1432.astrafinance.premium.lifetime")
                },
                isLoading: isPurchasing && selectedProductId == "com.suryasv1432.astrafinance.premium.lifetime"
            )
        }
    }
    
    // MARK: - Restore Button
    
    private var restoreButton: some View {
        Button {
            Task {
                await handleRestore()
            }
        } label: {
            Text("Restore Purchase")
                .font(.subheadline)
                .foregroundStyle(.blue)
        }
        .disabled(isPurchasing)
    }
    
    // MARK: - Terms Section
    
    private var termsSection: some View {
        VStack(spacing: 8) {
            Text("By continuing, you agree to our Terms of Service and Privacy Policy")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            
            Text("Subscriptions auto-renew unless cancelled. Cancel anytime in Settings.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }
    
    // MARK: - Helper Methods
    
    private func priceForProduct(_ productId: String) -> String? {
        return paywallManager.price(for: productId)
    }
    
    private func handlePurchase(_ productId: String) async {
        isPurchasing = true
        purchaseError = nil
        
        let success = await paywallManager.purchase(productId: productId, userId: userId)
        
        isPurchasing = false
        
        if success {
            toastManager.show(ToastItem(
                title: "Welcome to Premium!",
                message: "Your subscription is now active.",
                style: .success
            ))
            onPurchaseComplete?()
            dismiss()
        } else if let error = paywallManager.errorMessage {
            purchaseError = error
        }
    }
    
    private func handleRestore() async {
        isPurchasing = true
        
        let success = await paywallManager.restore(userId: userId)
        
        isPurchasing = false
        
        if success {
            toastManager.show(ToastItem(
                title: "Restore Successful",
                message: "Your purchases have been restored.",
                style: .success
            ))
            onPurchaseComplete?()
            dismiss()
        } else if let error = paywallManager.errorMessage {
            purchaseError = error
        }
    }
}

// MARK: - Subscription Card Component

private struct SubscriptionCard: View {
    let title: String
    let price: String
    let subtitle: String?
    let isSelected: Bool
    let isBestValue: Bool
    let action: () async -> Void
    let isLoading: Bool
    
    var body: some View {
        Button {
            Task {
                await action()
            }
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text(title)
                                .font(.headline)
                                .foregroundStyle(.primary)
                            
                            if isBestValue {
                                Text("BEST VALUE")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.orange, in: RoundedRectangle(cornerRadius: 6))
                            }
                        }
                        
                        if let subtitle = subtitle {
                            Text(subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    if isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text(price)
                            .font(.headline)
                            .foregroundStyle(.primary)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSelected ? Color.blue.opacity(0.1) : Color(.systemGray6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
    }
}

// MARK: - Preview

#Preview {
    PaywallView(userId: nil)
        .environmentObject(ToastManager())
}

