import Foundation
import Supabase
import SwiftData

final class BudgetService {
    private let supabase: SupabaseService

    init(supabaseService: SupabaseService = .shared) {
        self.supabase = supabaseService
    }

    // MARK: - CRUD

    func fetchBudgets(for userId: UUID) async throws -> [Budget] {
        do {
            return try await supabase.client.database
                .from("budgets")
                .select()
                .eq("user_id", value: userId.uuidString)
                .order("start_date", ascending: false)
                .execute()
                .value
        } catch {
            throw supabase.handle(error)
        }
    }

    func createBudget(_ budget: Budget) async throws -> Budget {
        do {
            return try await supabase.client.database
                .from("budgets")
                .insert(budget)
                .select()
                .single()
                .execute()
                .value
        } catch {
            throw supabase.handle(error)
        }
    }

    func updateBudget(_ budget: Budget) async throws -> Budget {
        do {
            return try await supabase.client.database
                .from("budgets")
                .update(budget)
                .eq("id", value: budget.id.uuidString)
                .select()
                .single()
                .execute()
                .value
        } catch {
            throw supabase.handle(error)
        }
    }

    func deleteBudget(id: UUID) async throws {
        do {
            _ = try await supabase.client.database
                .from("budgets")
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
        with budgets: [Budget],
        in context: ModelContext
    ) throws {
        let descriptor = FetchDescriptor<Budget>()
        let current = try context.fetch(descriptor)
        current.forEach { context.delete($0) }
        budgets.forEach { context.insert($0) }
        try context.save()
    }

    @MainActor
    func cacheOrUpdate(_ budget: Budget, in context: ModelContext) throws {
        let descriptor = FetchDescriptor<Budget>(
            predicate: #Predicate { $0.id == budget.id }
        )

        if let existing = try context.fetch(descriptor).first {
            existing.amount = budget.amount
            existing.categoryId = budget.categoryId
            existing.startDate = budget.startDate
            existing.endDate = budget.endDate
            existing.createdAt = budget.createdAt
        } else {
            context.insert(budget)
        }

        try context.save()
    }

    @MainActor
    func removeCachedBudget(id: UUID, in context: ModelContext) throws {
        let descriptor = FetchDescriptor<Budget>(
            predicate: #Predicate { $0.id == id }
        )
        if let existing = try context.fetch(descriptor).first {
            context.delete(existing)
            try context.save()
        }
    }

    // MARK: - Analytics

    func spentAmount(
        for budget: Budget,
        transactions: [Transaction]
    ) -> Int {
        transactions
            .filter { $0.type == .expense }
            .filter { $0.date >= budget.startDate && $0.date <= budget.endDate }
            .filter { budget.categoryId == nil || $0.categoryId == budget.categoryId }
            .map(\.amount)
            .reduce(0, +)
    }

    func remainingAmount(
        for budget: Budget,
        transactions: [Transaction]
    ) -> Int {
        max(0, budget.amount - spentAmount(for: budget, transactions: transactions))
    }

    func progress(
        for budget: Budget,
        transactions: [Transaction]
    ) -> Double {
        guard budget.amount > 0 else { return 0 }
        return Double(spentAmount(for: budget, transactions: transactions)) / Double(budget.amount)
    }
}

