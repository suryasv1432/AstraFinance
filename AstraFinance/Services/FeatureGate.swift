import Foundation
import Combine

/// User subscription tier
enum UserTier: String, Codable {
    case free
    case premium
}

/// Error thrown when feature limits are exceeded
enum FeatureGateError: LocalizedError {
    case aiLimitReached
    case transactionLimitReached
    
    var errorDescription: String? {
        switch self {
        case .aiLimitReached:
            return "You've reached your monthly AI message limit. Upgrade to Premium for unlimited AI insights."
        case .transactionLimitReached:
            return "You've reached your monthly transaction limit. Upgrade to Premium for unlimited transactions."
        }
    }
}

/// Singleton that manages feature gating based on subscription tier
/// Tracks usage limits for free users and automatically upgrades to premium when subscription is active
@MainActor
final class FeatureGate: ObservableObject {
    static let shared = FeatureGate()
    
    // MARK: - Published Properties
    
    @Published private(set) var currentTier: UserTier = .free
    @Published private(set) var aiMessagesThisMonth: Int = 0
    @Published private(set) var transactionsThisMonth: Int = 0
    
    // MARK: - Constants
    
    let aiLimitPerMonth: Int = 10
    let transactionLimitPerMonth: Int = 200
    
    // MARK: - Private Properties
    
    private let purchaseManager = PurchaseManager.shared
    private let userDefaults = UserDefaults.standard
    
    private let tierKey = "com.astra.finance.featuregate.tier"
    private let aiCountKey = "com.astra.finance.featuregate.ai_count"
    private let transactionCountKey = "com.astra.finance.featuregate.transaction_count"
    private let lastResetDateKey = "com.astra.finance.featuregate.last_reset_date"
    
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    
    private init() {
        loadPersistedState()
        startSubscriptionObserver()
        checkAndResetMonthlyCounters()
    }
    
    // MARK: - Public Methods
    
    /// Checks if user can send an AI message
    /// - Returns: True if allowed, false if limit reached
    func canSendAIMessage() -> Bool {
        guard currentTier == .free else { return true } // Premium users have unlimited
        return aiMessagesThisMonth < aiLimitPerMonth
    }
    
    /// Increments the AI message counter (only for free users)
    func incrementAICounter() {
        guard currentTier == .free else { return }
        aiMessagesThisMonth += 1
        persistAICount()
    }
    
    /// Checks if user can create a transaction
    /// - Returns: True if allowed, false if limit reached
    func canCreateTransaction() -> Bool {
        guard currentTier == .free else { return true } // Premium users have unlimited
        return transactionsThisMonth < transactionLimitPerMonth
    }
    
    /// Increments the transaction counter (only for free users)
    func incrementTransactionCounter() {
        guard currentTier == .free else { return }
        transactionsThisMonth += 1
        persistTransactionCount()
    }
    
    /// Resets monthly counters if a new month has started
    /// Should be called periodically (e.g., on app launch or when checking limits)
    func resetMonthlyCounters() {
        let calendar = Calendar.current
        let now = Date()
        
        guard let lastResetDate = userDefaults.object(forKey: lastResetDateKey) as? Date else {
            // First time - set reset date to now
            userDefaults.set(now, forKey: lastResetDateKey)
            return
        }
        
        // Check if we're in a different month
        if !calendar.isDate(lastResetDate, equalTo: now, toGranularity: .month) {
            aiMessagesThisMonth = 0
            transactionsThisMonth = 0
            userDefaults.set(now, forKey: lastResetDateKey)
            persistAICount()
            persistTransactionCount()
        }
    }
    
    /// Manually refreshes the tier based on current subscription status
    func refreshTier() async {
        let status = await purchaseManager.checkSubscriptionStatus()
        // Treat trial users as premium
        updateTier(isPremium: status.isActive || status.isOnTrial)
    }
    
    // MARK: - Private Methods
    
    private func startSubscriptionObserver() {
        purchaseManager.$subscriptionStatus
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                self?.updateTier(isPremium: status.isActive)
            }
            .store(in: &cancellables)
    }
    
    private func updateTier(isPremium: Bool) {
        // Check if user is on trial (treat trial as premium)
        let isOnTrial = purchaseManager.isOnTrial()
        let shouldBePremium = isPremium || isOnTrial
        
        let newTier: UserTier = shouldBePremium ? .premium : .free
        
        if newTier != currentTier {
            currentTier = newTier
            
            // Reset counters when upgrading to premium
            if newTier == .premium {
                aiMessagesThisMonth = 0
                transactionsThisMonth = 0
                persistAICount()
                persistTransactionCount()
            }
            
            persistTier()
        }
    }
    
    private func checkAndResetMonthlyCounters() {
        resetMonthlyCounters()
    }
    
    // MARK: - Persistence
    
    private func loadPersistedState() {
        // Load tier
        if let tierString = userDefaults.string(forKey: tierKey),
           let tier = UserTier(rawValue: tierString) {
            currentTier = tier
        }
        
        // Load AI count
        aiMessagesThisMonth = userDefaults.integer(forKey: aiCountKey)
        
        // Load transaction count
        transactionsThisMonth = userDefaults.integer(forKey: transactionCountKey)
    }
    
    private func persistTier() {
        userDefaults.set(currentTier.rawValue, forKey: tierKey)
    }
    
    private func persistAICount() {
        userDefaults.set(aiMessagesThisMonth, forKey: aiCountKey)
    }
    
    private func persistTransactionCount() {
        userDefaults.set(transactionsThisMonth, forKey: transactionCountKey)
    }
}

