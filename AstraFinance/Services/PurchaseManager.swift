import Foundation
import StoreKit

@MainActor
final class PurchaseManager: ObservableObject {
    
    static let shared = PurchaseManager()
    
    @Published var products: [Product] = []
    @Published var purchasedProductIDs: Set<String> = []
    @Published var subscriptionStatus: SubscriptionStatus = .init(isActive: false, productId: nil, expiresAt: nil)
    
    // Your IAP product IDs
    private let productIDs = [
        "com.suryasv1432.astrafinance.premium.month",
        "com.suryasv1432.astrafinance.premium.year",
        "com.suryasv1432.astrafinance.premium.lifetime"
    ]
    
    private init() {}

    // MARK: - Public Structs
    struct PurchaseResult {
        let success: Bool
        let cancelled: Bool
        let productId: String?
        let purchaseDate: Date?
        let expiresAt: Date?
        let transactionId: String?
    }
    
    struct SubscriptionStatus {
        let isActive: Bool
        let productId: String?
        let expiresAt: Date?
    }
    
    // MARK: - Load products
    func configure() async {
        do {
            let storeProducts = try await Product.products(for: productIDs)
            self.products = storeProducts
            await updateEntitlements()
            startTransactionListener()
        } catch {
            print("❌ Failed to load products:", error)
        }
    }
    
    // MARK: - Purchase product
    func purchase(productId: String) async -> PurchaseResult {
        guard let product = products.first(where: { $0.id == productId }) else {
            return .init(success: false, cancelled: false, productId: nil, purchaseDate: nil, expiresAt: nil, transactionId: nil)
        }
        
        do {
            let result = try await product.purchase()
            
            switch result {
            case .success(let verification):
                if let transaction = verify(verification) {
                    await transaction.finish()
                    
                    let expires = transaction.expirationDate
                    let id = transaction.id.description
                    
                    // Update local state
                    purchasedProductIDs.insert(productId)
                    subscriptionStatus = .init(isActive: true, productId: productId, expiresAt: expires)
                    
                    return .init(
                        success: true,
                        cancelled: false,
                        productId: productId,
                        purchaseDate: transaction.purchaseDate,
                        expiresAt: transaction.expirationDate,
                        transactionId: id
                    )
                }
                
            case .userCancelled:
                return .init(success: false, cancelled: true, productId: nil, purchaseDate: nil, expiresAt: nil, transactionId: nil)
                
            default:
                break
            }
        } catch {
            print("❌ Purchase failed:", error)
        }
        
        return .init(success: false, cancelled: false, productId: nil, purchaseDate: nil, expiresAt: nil, transactionId: nil)
    }
    
    // MARK: - Restore purchases
    func restorePurchases() async -> Bool {
        do {
            for await verification in Transaction.currentEntitlements {
                if let transaction = verify(verification) {
                    purchasedProductIDs.insert(transaction.productID)
                }
            }
            await updateEntitlements()
            return true
        } catch {
            print("❌ Restore failed:", error)
            return false
        }
    }
    
    // MARK: - Subscription check
    func checkSubscriptionStatus() async -> SubscriptionStatus {
        await updateEntitlements()
        return subscriptionStatus
    }
    
    // MARK: - Transaction listener
    func startTransactionListener() {
        Task.detached {
            for await result in Transaction.updates {
                if let transaction = self.verify(result) {
                    await transaction.finish()
                    await self.updateEntitlements()
                }
            }
        }
    }
    
    // MARK: - Helpers
    private func updateEntitlements() async {
        for await verification in Transaction.currentEntitlements {
            if let transaction = verify(verification) {
                purchasedProductIDs.insert(transaction.productID)
                subscriptionStatus = .init(
                    isActive: true,
                    productId: transaction.productID,
                    expiresAt: transaction.expirationDate
                )
                return
            }
        }
        
        // No active subscription
        subscriptionStatus = .init(isActive: false, productId: nil, expiresAt: nil)
    }
    
    private func verify<T>(_ result: VerificationResult<T>) -> T? {
        switch result {
        case .unverified:
            print("⚠️ Unverified transaction")
            return nil
        case .verified(let safe):
            return safe
        }
    }
}
