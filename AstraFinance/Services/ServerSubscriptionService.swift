import Foundation
import Supabase

/// Server-side subscription record matching the database schema
struct SubscriptionRecord: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let productId: String
    let purchaseId: String
    let purchaseDate: Date
    let expiresAt: Date?
    let rawReceipt: String?
    let trialStart: Date?
    let trialExpires: Date?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case productId = "product_id"
        case purchaseId = "purchase_id"
        case purchaseDate = "purchase_date"
        case expiresAt = "expires_at"
        case rawReceipt = "raw_receipt"
        case trialStart = "trial_start"
        case trialExpires = "trial_expires"
        case createdAt = "created_at"
    }

    init(
        id: UUID = UUID(),
        userId: UUID,
        productId: String,
        purchaseId: String,
        purchaseDate: Date,
        expiresAt: Date? = nil,
        rawReceipt: String? = nil,
        trialStart: Date? = nil,
        trialExpires: Date? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.productId = productId
        self.purchaseId = purchaseId
        self.purchaseDate = purchaseDate
        self.expiresAt = expiresAt
        self.rawReceipt = rawReceipt
        self.trialStart = trialStart
        self.trialExpires = trialExpires
        self.createdAt = createdAt
    }
}

/// Server-side subscription status from database verification
struct ServerSubscriptionStatus {
    let isActive: Bool
    let productId: String?
    let expiresAt: Date?
    let purchaseId: String?
    let purchaseDate: Date?
}

/// Service for managing subscription records on the server (Supabase)
final class ServerSubscriptionService {
    private let supabase: SupabaseService
    private let decoder = JSONDecoder.supabase

    init(supabaseService: SupabaseService = .shared) {
        self.supabase = supabaseService
    }

    // MARK: - Save Subscription Record

    /// Saves a subscription record to the Supabase database
    /// - Parameters:
    ///   - userId: The user's UUID as a string
    ///   - productId: The product identifier (e.g., "com.suryasv1432.astrafinance.premium.month")
    ///   - purchaseId: The transaction/purchase identifier from StoreKit
    ///   - purchaseDate: The date when the purchase was made
    ///   - expiresAt: Optional expiration date (nil for lifetime purchases)
    ///   - rawReceipt: Optional raw receipt data for server-side verification
    ///   - trialStart: Optional trial start date
    ///   - trialExpires: Optional trial expiration date
    /// - Returns: The created SubscriptionRecord
    /// - Throws: AppError if the operation fails
    func saveSubscriptionRecord(
        userId: String,
        productId: String,
        purchaseId: String,
        purchaseDate: Date,
        expiresAt: Date? = nil,
        rawReceipt: String? = nil,
        trialStart: Date? = nil,
        trialExpires: Date? = nil
    ) async throws -> SubscriptionRecord {
        guard let userIdUUID = UUID(uuidString: userId) else {
            throw AppError.invalidConfiguration("Invalid user ID format: \(userId)")
        }

        let record = SubscriptionRecord(
            userId: userIdUUID,
            productId: productId,
            purchaseId: purchaseId,
            purchaseDate: purchaseDate,
            expiresAt: expiresAt,
            rawReceipt: rawReceipt,
            trialStart: trialStart,
            trialExpires: trialExpires
        )

        do {
            let created: SubscriptionRecord = try await supabase.client.database
                .from("subscriptions")
                .insert(record)
                .select()
                .single()
                .execute()
                .value

            return created
        } catch {
            throw supabase.handle(error)
        }
    }

    // MARK: - Verify Subscription Record

    /// Verifies and returns the most recent active subscription for a user
    /// - Parameter userId: The user's UUID as a string
    /// - Returns: ServerSubscriptionStatus with the subscription information
    /// - Throws: AppError if the operation fails
    func verifySubscriptionRecord(userId: String) async throws -> ServerSubscriptionStatus {
        guard let userIdUUID = UUID(uuidString: userId) else {
            throw AppError.invalidConfiguration("Invalid user ID format: \(userId)")
        }

        do {
            // Query for all subscriptions for this user, ordered by purchase date (most recent first)
            let records: [SubscriptionRecord] = try await supabase.client.database
                .from("subscriptions")
                .select()
                .eq("user_id", value: userIdUUID.uuidString)
                .order("purchase_date", ascending: false)
                .execute()
                .value

            // Find the most recent active subscription
            let now = Date()
            for record in records {
                // Check if subscription is active
                // - If expiresAt is nil, it's a lifetime purchase (always active)
                // - If expiresAt exists, check if it's in the future
                let isActive = record.expiresAt == nil || record.expiresAt! > now

                if isActive {
                    return ServerSubscriptionStatus(
                        isActive: true,
                        productId: record.productId,
                        expiresAt: record.expiresAt,
                        purchaseId: record.purchaseId,
                        purchaseDate: record.purchaseDate
                    )
                }
            }

            // No active subscription found
            return ServerSubscriptionStatus(
                isActive: false,
                productId: nil,
                expiresAt: nil,
                purchaseId: nil,
                purchaseDate: nil
            )
        } catch {
            throw supabase.handle(error)
        }
    }

    // MARK: - Additional Helper Methods

    /// Fetches all subscription records for a user (including expired)
    /// - Parameter userId: The user's UUID as a string
    /// - Returns: Array of SubscriptionRecord sorted by purchase date (most recent first)
    /// - Throws: AppError if the operation fails
    func fetchAllSubscriptionRecords(userId: String) async throws -> [SubscriptionRecord] {
        guard let userIdUUID = UUID(uuidString: userId) else {
            throw AppError.invalidConfiguration("Invalid user ID format: \(userId)")
        }

        do {
            let records: [SubscriptionRecord] = try await supabase.client.database
                .from("subscriptions")
                .select()
                .eq("user_id", value: userIdUUID.uuidString)
                .order("purchase_date", ascending: false)
                .execute()
                .value

            return records
        } catch {
            throw supabase.handle(error)
        }
    }

    /// Updates an existing subscription record (e.g., for renewal)
    /// - Parameters:
    ///   - recordId: The UUID of the subscription record to update
    ///   - expiresAt: New expiration date
    /// - Returns: Updated SubscriptionRecord
    /// - Throws: AppError if the operation fails
    func updateSubscriptionExpiration(
        recordId: UUID,
        expiresAt: Date?
    ) async throws -> SubscriptionRecord {
        let updateData: [String: AnyCodable] = [
            "expires_at": AnyCodable(expiresAt)
        ]

        do {
            let updated: SubscriptionRecord = try await supabase.client.database
                .from("subscriptions")
                .update(updateData)
                .eq("id", value: recordId.uuidString)
                .select()
                .single()
                .execute()
                .value

            return updated
        } catch {
            throw supabase.handle(error)
        }
    }
}

// MARK: - Usage Examples

/*
 
 // Example 1: Save a subscription record after successful purchase
 Task {
     do {
         let userId = "550e8400-e29b-41d4-a716-446655440000" // User's UUID string
         let productId = "com.suryasv1432.astrafinance.premium.month"
         let purchaseId = "1000000123456789" // Transaction ID from StoreKit
         let purchaseDate = Date()
         let expiresAt = Calendar.current.date(byAdding: .month, value: 1, to: purchaseDate)
         
         let record = try await ServerSubscriptionService().saveSubscriptionRecord(
             userId: userId,
             productId: productId,
             purchaseId: purchaseId,
             purchaseDate: purchaseDate,
             expiresAt: expiresAt,
             rawReceipt: nil // Optional: include receipt data for server-side verification
         )
         
         print("Subscription saved: \(record.id)")
     } catch {
         print("Failed to save subscription: \(error.localizedDescription)")
     }
 }
 
 // Example 2: Verify subscription status on app launch
 Task {
     do {
         let userId = "550e8400-e29b-41d4-a716-446655440000"
         let status = try await ServerSubscriptionService().verifySubscriptionRecord(userId: userId)
         
         if status.isActive {
             print("User has active subscription: \(status.productId ?? "unknown")")
             if let expiresAt = status.expiresAt {
                 print("Expires at: \(expiresAt)")
             } else {
                 print("Lifetime subscription")
             }
         } else {
             print("No active subscription found")
         }
     } catch {
         print("Failed to verify subscription: \(error.localizedDescription)")
     }
 }
 
 // Example 3: Integration with PurchaseManager
 Task {
     // After successful purchase
     let purchaseResult = await PurchaseManager.shared.purchase(
         productId: "com.suryasv1432.astrafinance.premium.month"
     )
     
     switch purchaseResult {
     case .success(let transactionId, let purchaseDate, let expiresAt):
         // Save to server
         if let userId = AuthViewModel.shared.session?.user.id.uuidString {
             do {
                 let record = try await ServerSubscriptionService().saveSubscriptionRecord(
                     userId: userId,
                     productId: "com.suryasv1432.astrafinance.premium.month",
                     purchaseId: transactionId,
                     purchaseDate: purchaseDate,
                     expiresAt: expiresAt
                 )
                 print("Subscription synced to server: \(record.id)")
             } catch {
                 print("Failed to sync subscription: \(error.localizedDescription)")
             }
         }
     case .failure(let error):
         print("Purchase failed: \(error.localizedDescription)")
     case .cancelled:
         print("Purchase cancelled")
     }
 }
 
 // Example 4: Check subscription status periodically
 Task {
     if let userId = AuthViewModel.shared.session?.user.id.uuidString {
         let status = try await ServerSubscriptionService().verifySubscriptionRecord(userId: userId)
         
         // Update UI based on subscription status
         if status.isActive {
             // Enable premium features
         } else {
             // Show upgrade prompt
         }
     }
 }
 
 // Example 5: Fetch all subscription history
 Task {
     do {
         let userId = "550e8400-e29b-41d4-a716-446655440000"
         let records = try await ServerSubscriptionService().fetchAllSubscriptionRecords(userId: userId)
         
         print("User has \(records.count) subscription records")
         for record in records {
             print("- \(record.productId) purchased on \(record.purchaseDate)")
         }
     } catch {
         print("Failed to fetch records: \(error.localizedDescription)")
     }
 }
 
 */

