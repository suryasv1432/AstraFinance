import Foundation
import Supabase
import SwiftData
import AnyCodable

final class TransactionService {
    private let supabase: SupabaseService
    private var realtimeChannel: RealtimeChannel?
    private let decoder = JSONDecoder.supabase

    init(supabaseService: SupabaseService = .shared) {
        self.supabase = supabaseService
    }

    // MARK: - CRUD

    func fetchTransactions(for userId: UUID) async throws -> [Transaction] {
        do {
            let response: [Transaction] = try await supabase.client.database
                .from("transactions")
                .select()
                .eq("user_id", value: userId.uuidString)
                .order("date", ascending: false)
                .execute()
                .value

            return response
        } catch {
            throw supabase.handle(error)
        }
    }

    func createTransaction(_ transaction: Transaction) async throws -> Transaction {
        // Check feature gate before creating transaction
        await MainActor.run {
            FeatureGate.shared.resetMonthlyCounters()
        }
        
        let canCreate = await MainActor.run {
            FeatureGate.shared.canCreateTransaction()
        }
        
        guard canCreate else {
            throw FeatureGateError.transactionLimitReached
        }
        
        do {
            let created: Transaction = try await supabase.client.database
                .from("transactions")
                .insert(transaction)
                .select()
                .single()
                .execute()
                .value

            // Increment counter for free users after successful creation
            await MainActor.run {
                FeatureGate.shared.incrementTransactionCounter()
            }

            return created
        } catch {
            throw supabase.handle(error)
        }
    }

    func updateTransaction(_ transaction: Transaction) async throws -> Transaction {
        do {
            let updated: Transaction = try await supabase.client.database
                .from("transactions")
                .update(transaction)
                .eq("id", value: transaction.id.uuidString)
                .select()
                .single()
                .execute()
                .value

            return updated
        } catch {
            throw supabase.handle(error)
        }
    }

    func deleteTransaction(id: UUID) async throws {
        do {
            _ = try await supabase.client.database
                .from("transactions")
                .delete()
                .eq("id", value: id.uuidString)
                .execute()
        } catch {
            throw supabase.handle(error)
        }
    }

    // MARK: - SwiftData Cache

    @MainActor
    func replaceCache(
        with transactions: [Transaction],
        in context: ModelContext
    ) throws {
        let descriptor = FetchDescriptor<Transaction>()
        let current = try context.fetch(descriptor)
        current.forEach { context.delete($0) }
        transactions.forEach { context.insert($0) }
        try context.save()
    }

    @MainActor
    func cacheOrUpdate(_ transaction: Transaction, in context: ModelContext) throws {
        let descriptor = FetchDescriptor<Transaction>(
            predicate: #Predicate { $0.id == transaction.id }
        )

        if let existing = try context.fetch(descriptor).first {
            existing.amount = transaction.amount
            existing.categoryId = transaction.categoryId
            existing.type = transaction.type
            existing.date = transaction.date
            existing.note = transaction.note
            existing.createdAt = transaction.createdAt
        } else {
            context.insert(transaction)
        }

        try context.save()
    }

    @MainActor
    func removeCachedTransaction(id: UUID, in context: ModelContext) throws {
        let descriptor = FetchDescriptor<Transaction>(
            predicate: #Predicate { $0.id == id }
        )
        if let existing = try context.fetch(descriptor).first {
            context.delete(existing)
            try context.save()
        }
    }

    // MARK: - Realtime

    struct TransactionRealtimeEvent {
        let action: RealtimePostgresChangeEvent.Action
        let newRecord: Transaction?
        let oldRecord: Transaction?
    }

    func subscribeToTransactions(
        for userId: UUID,
        onReceive: @escaping (TransactionRealtimeEvent) -> Void
    ) async throws {
        try await unsubscribe()

        let channel = supabase.client.realtime.channel("public:transactions:\(userId.uuidString)")

        channel.on(
            .postgresChanges(
                event: .all,
                schema: "public",
                table: "transactions",
                filter: "user_id=eq.\(userId.uuidString)"
            )
        ) { [weak self] payload in
            guard let self else { return }

            let newRecord = payload.new.flatMap { self.decodeTransaction(from: $0) }
            let oldRecord = payload.old.flatMap { self.decodeTransaction(from: $0) }

            let event = TransactionRealtimeEvent(
                action: payload.eventType,
                newRecord: newRecord,
                oldRecord: oldRecord
            )

            DispatchQueue.main.async {
                onReceive(event)
            }
        }

        try await channel.subscribe()
        realtimeChannel = channel
    }

    func unsubscribe() async throws {
        if let channel = realtimeChannel {
            try await channel.unsubscribe()
            realtimeChannel = nil
        }
    }

    private func decodeTransaction(from dictionary: [String: AnyCodable]) -> Transaction? {
        do {
            let data = try JSONSerialization.data(withJSONObject: dictionary.mapValues { $0.value })
            return try decoder.decode(Transaction.self, from: data)
        } catch {
            return nil
        }
    }
}

