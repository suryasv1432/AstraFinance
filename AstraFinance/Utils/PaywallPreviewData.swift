import Foundation
import StoreKit

/// Preview data and mock models for PaywallView development and testing
enum PaywallPreviewData {
    
    // MARK: - Mock Products
    
    static var mockMonthlyProduct: Product {
        // Note: This is a preview helper - actual products come from StoreKit
        // In previews, we'll use placeholder data
        fatalError("Use preview environment with real StoreKit products or mock views")
    }
    
    static var mockYearlyProduct: Product {
        fatalError("Use preview environment with real StoreKit products or mock views")
    }
    
    static var mockLifetimeProduct: Product {
        fatalError("Use preview environment with real StoreKit products or mock views")
    }
    
    // MARK: - Preview Subscription Status
    
    static var previewSubscriptionStatus: SubscriptionStatus {
        SubscriptionStatus(
            isActive: false,
            productId: nil,
            expiresAt: nil
        )
    }
    
    static var previewActiveSubscriptionStatus: SubscriptionStatus {
        SubscriptionStatus(
            isActive: true,
            productId: "com.suryasv1432.astrafinance.premium.year",
            expiresAt: Calendar.current.date(byAdding: .year, value: 1, to: Date())
        )
    }
    
    // MARK: - Preview Purchase Results
    
    static var previewSuccessResult: PurchaseResult {
        .success(
            transactionId: "1000000123456789",
            purchaseDate: Date(),
            expiresAt: Calendar.current.date(byAdding: .month, value: 1, to: Date())
        )
    }
    
    static var previewFailureResult: PurchaseResult {
        .failure(NSError(
            domain: "Preview",
            code: -1,
            userInfo: [NSLocalizedDescriptionKey: "Preview error message"]
        ))
    }
    
    static var previewCancelledResult: PurchaseResult {
        .cancelled
    }
    
    // MARK: - Preview Server Subscription Status
    
    static var previewServerStatus: ServerSubscriptionStatus {
        ServerSubscriptionStatus(
            isActive: true,
            productId: "com.suryasv1432.astrafinance.premium.month",
            expiresAt: Calendar.current.date(byAdding: .month, value: 1, to: Date()),
            purchaseId: "1000000123456789",
            purchaseDate: Date()
        )
    }
    
    // MARK: - Preview Subscription Record
    
    static var previewSubscriptionRecord: SubscriptionRecord {
        SubscriptionRecord(
            userId: UUID(),
            productId: "com.suryasv1432.astrafinance.premium.month",
            purchaseId: "1000000123456789",
            purchaseDate: Date(),
            expiresAt: Calendar.current.date(byAdding: .month, value: 1, to: Date()),
            rawReceipt: nil
        )
    }
    
    // MARK: - Preview User IDs
    
    static var previewUserId: String {
        "550e8400-e29b-41d4-a716-446655440000"
    }
    
    // MARK: - Preview Product Prices (for UI development)
    
    static var previewPrices: [String: String] {
        [
            "com.suryasv1432.astrafinance.premium.month": "$4.99 / month",
            "com.suryasv1432.astrafinance.premium.year": "$29.99 / year",
            "com.suryasv1432.astrafinance.premium.lifetime": "$49.99"
        ]
    }
    
    // MARK: - Preview Benefits List
    
    static var previewBenefits: [String] {
        [
            "Unlimited AI Insights",
            "Unlimited Budgets",
            "Export Reports",
            "Premium Themes",
            "Cloud Backup & Sync"
        ]
    }
}

// MARK: - Preview Helpers for SwiftUI

extension PaywallPreviewData {
    /// Creates a preview-friendly PaywallManager mock
    /// Note: In actual previews, you may want to use a real PaywallManager instance
    /// or create a protocol-based mock for testing
    static func createPreviewPaywallManager() -> PaywallManager {
        return PaywallManager.shared
    }
}

