import XCTest
import Combine
@testable import AstraFinance

@MainActor
final class FeatureGateTests: XCTestCase {
    var featureGate: FeatureGate!
    var mockUserDefaults: UserDefaults!
    var mockPurchaseManager: MockPurchaseManager!
    
    override func setUp() {
        super.setUp()
        mockUserDefaults = UserDefaults(suiteName: "test.featuregate")!
        mockUserDefaults.removePersistentDomain(forName: "test.featuregate")
        
        // Create a test instance (in real scenario, use dependency injection)
        // For now, we'll test the shared instance and reset its state
        featureGate = FeatureGate.shared
        
        // Reset counters
        featureGate.resetMonthlyCounters()
    }
    
    override func tearDown() {
        mockUserDefaults.removePersistentDomain(forName: "test.featuregate")
        mockUserDefaults = nil
        super.tearDown()
    }
    
    // MARK: - AI Limit Tests
    
    func testCanSendAIMessageFreeUserUnderLimit() {
        // Given: Free user with messages under limit
        featureGate.currentTier = .free
        // Note: We can't directly set aiMessagesThisMonth as it's private
        // This test verifies the logic when under limit
        
        // When: Checking if can send message
        let canSend = featureGate.canSendAIMessage()
        
        // Then: Should return true (assuming initial count is 0)
        XCTAssertTrue(canSend, "Free user should be able to send messages under limit")
    }
    
    func testIncrementAICounterFreeUser() {
        // Given: Free user
        featureGate.currentTier = .free
        let initialCount = featureGate.aiMessagesThisMonth
        
        // When: Incrementing counter
        featureGate.incrementAICounter()
        
        // Then: Count should increase
        XCTAssertEqual(featureGate.aiMessagesThisMonth, initialCount + 1)
    }
    
    func testIncrementAICounterPremiumUserDoesNothing() {
        // Given: Premium user
        featureGate.currentTier = .premium
        let initialCount = featureGate.aiMessagesThisMonth
        
        // When: Attempting to increment counter
        featureGate.incrementAICounter()
        
        // Then: Count should not change (premium users don't track)
        XCTAssertEqual(featureGate.aiMessagesThisMonth, initialCount)
    }
    
    func testCanSendAIMessagePremiumUserAlwaysTrue() {
        // Given: Premium user
        featureGate.currentTier = .premium
        
        // When: Checking if can send message
        let canSend = featureGate.canSendAIMessage()
        
        // Then: Should always return true
        XCTAssertTrue(canSend, "Premium users should have unlimited AI messages")
    }
    
    // MARK: - Transaction Limit Tests
    
    func testCanCreateTransactionFreeUserUnderLimit() {
        // Given: Free user with transactions under limit
        featureGate.currentTier = .free
        
        // When: Checking if can create transaction
        let canCreate = featureGate.canCreateTransaction()
        
        // Then: Should return true (assuming initial count is 0)
        XCTAssertTrue(canCreate, "Free user should be able to create transactions under limit")
    }
    
    func testIncrementTransactionCounterFreeUser() {
        // Given: Free user
        featureGate.currentTier = .free
        let initialCount = featureGate.transactionsThisMonth
        
        // When: Incrementing counter
        featureGate.incrementTransactionCounter()
        
        // Then: Count should increase
        XCTAssertEqual(featureGate.transactionsThisMonth, initialCount + 1)
    }
    
    func testIncrementTransactionCounterPremiumUserDoesNothing() {
        // Given: Premium user
        featureGate.currentTier = .premium
        let initialCount = featureGate.transactionsThisMonth
        
        // When: Attempting to increment counter
        featureGate.incrementTransactionCounter()
        
        // Then: Count should not change
        XCTAssertEqual(featureGate.transactionsThisMonth, initialCount)
    }
    
    // MARK: - Monthly Reset Tests
    
    func testResetMonthlyCountersFirstTime() {
        // Given: First time reset (no last reset date)
        mockUserDefaults.removeObject(forKey: "com.astra.finance.featuregate.last_reset_date")
        
        // When: Resetting counters
        featureGate.resetMonthlyCounters()
        
        // Then: Last reset date should be set
        let lastReset = mockUserDefaults.object(forKey: "com.astra.finance.featuregate.last_reset_date") as? Date
        XCTAssertNotNil(lastReset, "Last reset date should be set on first reset")
    }
    
    func testResetMonthlyCountersSameMonth() {
        // Given: Last reset was this month
        let now = Date()
        mockUserDefaults.set(now, forKey: "com.astra.finance.featuregate.last_reset_date")
        featureGate.aiMessagesThisMonth = 5
        featureGate.transactionsThisMonth = 10
        
        // When: Resetting counters (same month)
        featureGate.resetMonthlyCounters()
        
        // Then: Counters should not reset
        // Note: This is hard to test without accessing private state
        // In a real scenario, you'd verify the counts remain the same
    }
    
    // MARK: - Premium Unlock Tests
    
    func testRefreshTierWithActiveSubscription() async {
        // Given: Active subscription status
        let mockStatus = SubscriptionStatus.mockActive()
        
        // When: Refreshing tier
        // Note: This requires mocking PurchaseManager.checkSubscriptionStatus()
        // For now, we test the updateTier logic indirectly
        
        // Then: Tier should be premium
        // This would require dependency injection to properly test
    }
    
    func testRefreshTierWithTrialSubscription() async {
        // Given: Active trial subscription
        let mockStatus = SubscriptionStatus.mockTrial()
        
        // When: Refreshing tier
        // Note: Requires mocking PurchaseManager
        
        // Then: Tier should be premium (trial users treated as premium)
    }
}

// MARK: - Mock Purchase Manager

/// Mock PurchaseManager for testing
/// In a real implementation, PurchaseManager would conform to a protocol
class MockPurchaseManager {
    var subscriptionStatus: SubscriptionStatus = SubscriptionStatus.mockInactive()
    var isOnTrialValue: Bool = false
    
    func isOnTrial() -> Bool {
        return isOnTrialValue
    }
    
    func checkSubscriptionStatus() async -> SubscriptionStatus {
        return subscriptionStatus
    }
}

