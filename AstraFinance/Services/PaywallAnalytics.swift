import Foundation

/// Analytics events for paywall interactions
enum PaywallEvent {
    case paywallShown
    case purchaseInitiated(productId: String)
    case purchaseSuccess(productId: String)
    case purchaseFailed(productId: String, reason: String)
    case restoreSuccess
    case restoreFailed(reason: String)
    
    var name: String {
        switch self {
        case .paywallShown: return "paywall_shown"
        case .purchaseInitiated: return "purchase_initiated"
        case .purchaseSuccess: return "purchase_success"
        case .purchaseFailed: return "purchase_failed"
        case .restoreSuccess: return "restore_success"
        case .restoreFailed: return "restore_failed"
        }
    }
    
    var parameters: [String: Any] {
        switch self {
        case .paywallShown:
            return [:]
        case .purchaseInitiated(let productId):
            return ["product_id": productId]
        case .purchaseSuccess(let productId):
            return ["product_id": productId]
        case .purchaseFailed(let productId, let reason):
            return ["product_id": productId, "reason": reason]
        case .restoreSuccess:
            return [:]
        case .restoreFailed(let reason):
            return ["reason": reason]
        }
    }
}

/// Service for tracking paywall analytics events
/// Can be extended to send events to analytics providers (Firebase, Mixpanel, etc.)
final class PaywallAnalytics {
    static let shared = PaywallAnalytics()
    
    private init() {}
    
    /// Tracks a paywall analytics event
    /// - Parameter event: The event to track
    func track(_ event: PaywallEvent) {
        // Log to console (can be replaced with actual analytics service)
        print("[PaywallAnalytics] \(event.name) - \(event.parameters)")
        
        // TODO: Integrate with analytics service
        // Example: FirebaseAnalytics.logEvent(event.name, parameters: event.parameters)
        // Example: Mixpanel.mainInstance().track(event: event.name, properties: event.parameters)
    }
    
    /// Convenience method for tracking paywall shown
    func trackPaywallShown() {
        track(.paywallShown)
    }
    
    /// Convenience method for tracking purchase initiated
    /// - Parameter productId: Product identifier
    func trackPurchaseInitiated(productId: String) {
        track(.purchaseInitiated(productId: productId))
    }
    
    /// Convenience method for tracking purchase success
    /// - Parameter productId: Product identifier
    func trackPurchaseSuccess(productId: String) {
        track(.purchaseSuccess(productId: productId))
    }
    
    /// Convenience method for tracking purchase failure
    /// - Parameters:
    ///   - productId: Product identifier
    ///   - reason: Failure reason
    func trackPurchaseFailed(productId: String, reason: String) {
        track(.purchaseFailed(productId: productId, reason: reason))
    }
    
    /// Convenience method for tracking restore success
    func trackRestoreSuccess() {
        track(.restoreSuccess)
    }
    
    /// Convenience method for tracking restore failure
    /// - Parameter reason: Failure reason
    func trackRestoreFailed(reason: String) {
        track(.restoreFailed(reason: reason))
    }
}

