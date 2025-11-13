import Foundation
import SwiftData
import Supabase
import SwiftUI

struct BudgetSummary: Identifiable {
    let id: UUID
    let title: String
    let amount: Int
    let spent: Int
    let remaining: Int
    let progress: Double
    let startDate: Date
    let endDate: Date
    let categoryName: String
}

@MainActor
final class BudgetViewModel: ObservableObject {
    @Published private(set) var budgets: [Budget] = []
    @Published private(set) var categories: [Category] = []
    @Published private(set) var transactions: [Transaction] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let budgetService: BudgetService
    private let transactionService: TransactionService
    private let supabase: SupabaseService
    private var currentUserId: UUID?
    private var modelContext: ModelContext?

    init(
        budgetService: BudgetService = BudgetService(),
        transactionService: TransactionService = TransactionService(),
        supabaseService: SupabaseService = .shared
    ) {
        self.budgetService = budgetService
        self.transactionService = transactionService
        self.supabase = supabaseService
    }

    func configure(userId: UUID, context: ModelContext) {
        currentUserId = userId
        modelContext = context
        Task {
            await loadCache()
            await refresh()
        }
    }

    func refresh() async {
        guard let userId = currentUserId else { return }

        isLoading = true
        errorMessage = nil

        do {
            let remoteBudgets = try await budgetService.fetchBudgets(for: userId)
            budgets = remoteBudgets
            let remoteTransactions = try await transactionService.fetchTransactions(for: userId)
            transactions = remoteTransactions

            let remoteCategories: [Category] = try await supabase.client.database
                .from("categories")
                .select()
                .or("user_id.eq.\(userId.uuidString),user_id.is.null")
                .order("name", ascending: true)
                .execute()
                .value
            categories = remoteCategories

            if let context = modelContext {
                try budgetService.replaceCache(with: remoteBudgets, in: context)
                try transactionService.replaceCache(with: remoteTransactions, in: context)
                try replaceCategoryCache(remoteCategories, in: context)
            }
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func add(_ budget: Budget) async {
        isLoading = true
        errorMessage = nil

        do {
            let created = try await budgetService.createBudget(budget)
            budgets.append(created)
            if let context = modelContext {
                try budgetService.cacheOrUpdate(created, in: context)
            }
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func update(_ budget: Budget) async {
        isLoading = true
        errorMessage = nil

        do {
            let updated = try await budgetService.updateBudget(budget)
            if let index = budgets.firstIndex(where: { $0.id == updated.id }) {
                budgets[index] = updated
            }
            if let context = modelContext {
                try budgetService.cacheOrUpdate(updated, in: context)
            }
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func delete(_ budget: Budget) async {
        isLoading = true
        errorMessage = nil

        do {
            try await budgetService.deleteBudget(id: budget.id)
            budgets.removeAll { $0.id == budget.id }
            if let context = modelContext {
                try budgetService.removeCachedBudget(id: budget.id, in: context)
            }
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func summaries() -> [BudgetSummary] {
        budgets.map { budget in
            let spent = budgetService.spentAmount(for: budget, transactions: transactions)
            let remaining = max(0, budget.amount - spent)
            let progress = budgetService.progress(for: budget, transactions: transactions)
            let categoryName = categoryName(for: budget.categoryId)

            return BudgetSummary(
                id: budget.id,
                title: categoryName,
                amount: budget.amount,
                spent: spent,
                remaining: remaining,
                progress: progress,
                startDate: budget.startDate,
                endDate: budget.endDate,
                categoryName: categoryName
            )
        }
        .sorted { $0.startDate > $1.startDate }
    }

    func categoryName(for id: UUID?) -> String {
        guard let id,
              let category = categories.first(where: { $0.id == id }) else {
            return "All Spending"
        }
        return category.name
    }

    func categoryOptions() -> [Category] {
        categories.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func shouldNotify(for budget: Budget) -> Bool {
        let progress = budgetService.progress(for: budget, transactions: transactions)
        return progress >= 0.8 && progress < 1.0
    }

    func formattedCurrency(_ amount: Int) -> String {
        let value = Double(amount) / 100.0
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }

    // MARK: - Private

    private func loadCache() async {
        guard let context = modelContext else { return }
        do {
            budgets = try context.fetch(FetchDescriptor<Budget>())
            categories = try context.fetch(FetchDescriptor<Category>())
            transactions = try context.fetch(FetchDescriptor<Transaction>())
        } catch {
            // ignore cache errors
        }
    }

    private func replaceCategoryCache(
        _ categories: [Category],
        in context: ModelContext
    ) throws {
        let descriptor = FetchDescriptor<Category>()
        let cached = try context.fetch(descriptor)
        cached.forEach { context.delete($0) }
        categories.forEach { context.insert($0) }
        try context.save()
    }

    private func handle(_ error: Error) {
        let appError = supabase.handle(error)
        errorMessage = appError.localizedDescription
    }
}

