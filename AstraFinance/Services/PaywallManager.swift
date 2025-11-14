import Foundation
import StoreKit

/// Manager that coordinates PurchaseManager and ServerSubscriptionService
/// Handles purchase flow, server sync, and premium status checks
@MainActor
final class PaywallManager: ObservableObject {
    static let shared = PaywallManager()
    
    private let purchaseManager = PurchaseManager.shared
    private let serverService = ServerSubscriptionService()
    
    @Published var isPremium: Bool = false
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private init() {
        // Load initial premium status
        Task {
            await refreshPremiumStatus()
        }
    }
    
    // MARK: - Public Methods
    
    /// Shows the paywall (typically called from UI)
    /// This is a convenience method - the actual UI is handled by PaywallView
    func showPaywall() {
        // This method can be used to trigger paywall presentation
        // The actual presentation is handled by the view layer
    }
    
    /// Purchases a product and syncs to server
    /// - Parameters:
    ///   - productId: The product identifier to purchase
    ///   - userId: The user's UUID string (from auth session)
    /// - Returns: True if purchase was successful, false otherwise
    func purchase(productId: String, userId: String?) async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        // Perform purchase through PurchaseManager
        let result = await purchaseManager.purchase(productId: productId)
        
        switch result {
        case .success(let transactionId, let purchaseDate, let expiresAt, let trialStart, let trialExpires):
            // Sync to server if user is authenticated
            if let userId = userId {
                do {
                    _ = try await serverService.saveSubscriptionRecord(
                        userId: userId,
                        productId: productId,
                        purchaseId: transactionId,
                        purchaseDate: purchaseDate,
                        expiresAt: expiresAt,
                        rawReceipt: nil,
                        trialStart: trialStart,
                        trialExpires: trialExpires
                    )
                } catch {
                    // Log error but don't fail the purchase
                    print("[PaywallManager] Failed to sync to server: \(error.localizedDescription)")
                }
            }
            
            // Update local premium status
            await refreshPremiumStatus()
            return true
            
        case .failure(let error):
            errorMessage = error.localizedDescription
            return false
            
        case .cancelled:
            return false
        }
    }
    
    /// Restores previously purchased subscriptions
    /// - Parameter userId: The user's UUID string (optional, for server sync)
    /// - Returns: True if restore was successful, false otherwise
    func restore(userId: String?) async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        // Restore through PurchaseManager
        let activeProducts = await purchaseManager.restorePurchases()
        
        if !activeProducts.isEmpty {
            // Update local premium status
            await refreshPremiumStatus()
            
            // Optionally sync to server
            if let userId = userId {
                // Verify server status matches
                do {
                    let serverStatus = try await serverService.verifySubscriptionRecord(userId: userId)
                    if !serverStatus.isActive {
                        // If server doesn't have active subscription but client does,
                        // we could sync, but typically restore is just for client-side
                        print("[PaywallManager] Server subscription status differs from client")
                    }
                } catch {
                    print("[PaywallManager] Failed to verify server status: \(error.localizedDescription)")
                }
            }
            
            return true
        } else {
            errorMessage = "No active subscriptions found"
            return false
        }
    }
    
    /// Checks if the user has an active premium subscription
    /// - Returns: True if user is premium, false otherwise
    func isUserPremium() -> Bool {
        return isPremium
    }
    
    /// Refreshes the premium status from PurchaseManager
    func refreshPremiumStatus() async {
        let status = await purchaseManager.checkSubscriptionStatus()
        isPremium = status.isActive
    }
    
    /// Gets the formatted price for a product
    /// - Parameter productId: The product identifier
    /// - Returns: Formatted price string, or nil if product not found
    func price(for productId: String) -> String? {
        guard let product = purchaseManager.products.first(where: { $0.id == productId }) else {
            return nil
        }
        return product.displayPrice
    }
    
    /// Gets the product for a given product ID
    /// - Parameter productId: The product identifier
    /// - Returns: Product if found, nil otherwise
    func product(for productId: String) -> Product? {
        return purchaseManager.products.first(where: { $0.id == productId })
    }
}

