import Foundation
import Supabase

/// Backup data structure for export/import
struct BackupData: Codable {
    let transactions: [Transaction]
    let budgets: [Budget]
    let categories: [Category]
    let exportDate: Date
    let version: String
    
    init(transactions: [Transaction], budgets: [Budget], categories: [Category]) {
        self.transactions = transactions
        self.budgets = budgets
        self.categories = categories
        self.exportDate = Date()
        self.version = "1.0"
    }
}

/// Service for cloud backup and restore using Supabase Storage
/// Requires premium subscription
final class CloudBackupService {
    private let supabase: SupabaseService
    private let featureGate = FeatureGate.shared
    private let bucketName = "backups"
    private let encoder = JSONEncoder.supabase
    private let decoder = JSONDecoder.supabase
    
    init(supabaseService: SupabaseService = .shared) {
        self.supabase = supabaseService
    }
    
    // MARK: - Upload Backup
    
    /// Uploads user data to Supabase Storage
    /// - Parameters:
    ///   - userId: User's UUID
    ///   - transactions: Array of transactions to backup
    ///   - budgets: Array of budgets to backup
    ///   - categories: Array of categories to backup
    /// - Returns: URL of the uploaded backup file
    /// - Throws: FeatureGateError if user is not premium, or AppError for other failures
    func uploadBackup(
        userId: UUID,
        transactions: [Transaction],
        budgets: [Budget],
        categories: [Category]
    ) async throws -> URL {
        // Check premium status
        let isPremium = await MainActor.run { featureGate.currentTier == .premium }
        guard isPremium else {
            throw FeatureGateError.aiLimitReached // Reusing for premium gate
        }
        
        let backupData = BackupData(
            transactions: transactions,
            budgets: budgets,
            categories: categories
        )
        
        do {
            let jsonData = try encoder.encode(backupData)
            let timestamp = Int(Date().timeIntervalSince1970)
            let fileName = "\(userId.uuidString)/backup-\(timestamp).json"
            
            // Upload to Supabase Storage
            let file = try await supabase.client.storage
                .from(bucketName)
                .upload(
                    path: fileName,
                    file: jsonData,
                    options: FileOptions(
                        contentType: "application/json",
                        upsert: false
                    )
                )
            
            // Get public URL
            let url = try await supabase.client.storage
                .from(bucketName)
                .getPublicURL(path: fileName)
            
            return url
        } catch {
            throw supabase.handle(error)
        }
    }
    
    // MARK: - Restore Backup
    
    /// Restores user data from a backup URL
    /// - Parameter url: URL of the backup file
    /// - Returns: BackupData containing restored data
    /// - Throws: FeatureGateError if user is not premium, or AppError for other failures
    func restoreBackup(url: URL) async throws -> BackupData {
        // Check premium status
        let isPremium = await MainActor.run { featureGate.currentTier == .premium }
        guard isPremium else {
            throw FeatureGateError.aiLimitReached // Reusing for premium gate
        }
        
        do {
            // Download the backup file
            let (data, _) = try await URLSession.shared.data(from: url)
            
            // Decode backup data
            let backupData = try decoder.decode(BackupData.self, from: data)
            
            return backupData
        } catch {
            if let decodingError = error as? DecodingError {
                throw AppError.decoding("Failed to decode backup: \(decodingError.localizedDescription)")
            }
            throw AppError.network("Failed to download backup: \(error.localizedDescription)")
        }
    }
    
    // MARK: - List Backups
    
    /// Lists all available backups for a user
    /// - Parameter userId: User's UUID
    /// - Returns: Array of backup file paths
    /// - Throws: AppError if operation fails
    func listBackups(userId: UUID) async throws -> [String] {
        let isPremium = await MainActor.run { featureGate.currentTier == .premium }
        guard isPremium else {
            throw FeatureGateError.aiLimitReached
        }
        
        do {
            let files = try await supabase.client.storage
                .from(bucketName)
                .list(path: userId.uuidString)
            
            return files.map { $0.name }
                .filter { $0.hasSuffix(".json") }
                .sorted(by: >) // Most recent first
        } catch {
            throw supabase.handle(error)
        }
    }
    
    // MARK: - Delete Backup
    
    /// Deletes a backup file
    /// - Parameters:
    ///   - userId: User's UUID
    ///   - fileName: Name of the backup file to delete
    /// - Throws: AppError if operation fails
    func deleteBackup(userId: UUID, fileName: String) async throws {
        let isPremium = await MainActor.run { featureGate.currentTier == .premium }
        guard isPremium else {
            throw FeatureGateError.aiLimitReached
        }
        
        do {
            let path = "\(userId.uuidString)/\(fileName)"
            try await supabase.client.storage
                .from(bucketName)
                .remove(paths: [path])
        } catch {
            throw supabase.handle(error)
        }
    }
}

