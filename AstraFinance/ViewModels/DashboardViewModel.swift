import Foundation
import Supabase
import SwiftData
import SwiftUI

struct MonthlySummary: Identifiable, Codable {
    var id: Date { month }
    let month: Date
    let totalIncome: Int
    let totalExpense: Int
}

struct CategorySummary: Identifiable, Codable {
    let id: UUID
    let name: String
    let expenseAmount: Int
}

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published private(set) var transactions: [Transaction] = []
    @Published private(set) var monthlySummaries: [MonthlySummary] = []
    @Published private(set) var categorySummaries: [CategorySummary] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let transactionService: TransactionService
    private let supabase: SupabaseService
    private var currentUserId: UUID?
    private var modelContext: ModelContext?

    init(
        transactionService: TransactionService = TransactionService(),
        supabaseService: SupabaseService = .shared
    ) {
        self.transactionService = transactionService
        self.supabase = supabaseService
    }

    func configure(userId: UUID, context: ModelContext) {
        currentUserId = userId
        modelContext = context
        Task {
            await loadCachedTransactions()
            await refresh()
        }
    }

    // MARK: - Data Loading

    func refresh() async {
        guard let userId = currentUserId else { return }

        isLoading = true
        errorMessage = nil

        do {
            let remoteTransactions = try await transactionService.fetchTransactions(for: userId)
            transactions = remoteTransactions
            if let context = modelContext {
                try transactionService.replaceCache(with: remoteTransactions, in: context)
            }

            monthlySummaries = try await fetchMonthlySummary()
            categorySummaries = try await fetchCategorySummary()
        } catch {
            handle(error)
        }

        isLoading = false
    }

    private func loadCachedTransactions() async {
        guard let context = modelContext else { return }
        do {
            let descriptor = FetchDescriptor<Transaction>()
            transactions = try context.fetch(descriptor)
        } catch {
            // ignore cache errors
        }
    }

    private func fetchMonthlySummary() async throws -> [MonthlySummary] {
        struct MonthlySummaryDTO: Decodable {
            let month: Date
            let total_income: Int
            let total_expense: Int
        }

        let entries: [MonthlySummaryDTO] = try await supabase.client.database
            .from("view_monthly_summary")
            .select()
            .order("month", ascending: true)
            .execute()
            .value

        return entries.compactMap { entry in
            MonthlySummary(
                month: entry.month,
                totalIncome: entry.total_income,
                totalExpense: entry.total_expense
            )
        }
    }

    private func fetchCategorySummary() async throws -> [CategorySummary] {
        struct CategorySummaryDTO: Decodable {
            let category_id: UUID?
            let name: String?
            let expense_amount: Int
        }

        let entries: [CategorySummaryDTO] = try await supabase.client.database
            .from("view_category_summary")
            .select()
            .order("expense_amount", ascending: false)
            .limit(10)
            .execute()
            .value

        return entries.enumerated().map { index, entry in
            let fallbackIdString = String(format: "00000000-0000-0000-0000-%012d", index)
            let identifier = entry.category_id ?? UUID(uuidString: fallbackIdString) ?? UUID()
            return CategorySummary(
                id: identifier,
                name: entry.name ?? "Uncategorized",
                expenseAmount: entry.expense_amount
            )
        }
    }

    private func handle(_ error: Error) {
        let appError = supabase.handle(error)
        errorMessage = appError.localizedDescription
    }

    // MARK: - Metrics

    var totalIncome: Int {
        transactions.filter { $0.type == .income }.map(\.amount).reduce(0, +)
    }

    var totalExpense: Int {
        transactions.filter { $0.type == .expense }.map(\.amount).reduce(0, +)
    }

    var balance: Int {
        totalIncome - totalExpense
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
}

