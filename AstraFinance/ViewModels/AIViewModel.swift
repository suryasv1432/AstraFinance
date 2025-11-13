import Foundation
import Combine
import Supabase

struct AIInsight: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let detail: String
    let icon: String
    let colorHex: String
}

@MainActor
final class AIViewModel: ObservableObject {
    @Published private(set) var messages: [AIMessage] = []
    @Published var inputText: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published private(set) var insights: [AIInsight] = []

    private let aiService: AIService
    private let transactionService: TransactionService
    private let budgetService: BudgetService
    private var currentUserId: UUID?

    init(
        aiService: AIService = AIService(),
        transactionService: TransactionService = TransactionService(),
        budgetService: BudgetService = BudgetService()
    ) {
        self.aiService = aiService
        self.transactionService = transactionService
        self.budgetService = budgetService
    }

    func configure(userId: UUID) {
        guard currentUserId != userId else { return }
        currentUserId = userId
        Task { await loadMessages() }
        Task { await generateSpendingInsights() }
    }

    func loadMessages() async {
        guard let userId = currentUserId else { return }

        isLoading = true
        errorMessage = nil

        do {
            messages = try await aiService.fetchMessages(for: userId)
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func sendMessage() async {
        guard let userId = currentUserId else { return }
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        isLoading = true
        errorMessage = nil

        do {
            let userMessage = try await aiService.sendChatMessage(trimmed, userId: userId)
            messages.append(userMessage)
            inputText = ""

            let response = try await aiService.generateInsights(
                prompt: trimmed,
                history: messages,
                userId: userId
            )
            messages.append(response)
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func regenerateInsights() async {
        await generateSpendingInsights()
    }

    func clearConversation() async {
        guard let userId = currentUserId else { return }
        isLoading = true
        errorMessage = nil
        do {
            try await aiService.clearMessages(for: userId)
            messages.removeAll()
        } catch {
            handle(error)
        }
        isLoading = false
    }

    private func generateSpendingInsights() async {
        guard let userId = currentUserId else { return }
        do {
            let transactions = try await transactionService.fetchTransactions(for: userId)
            let budgets = try await budgetService.fetchBudgets(for: userId)

            let expenseTransactions = transactions.filter { $0.type == .expense }
            let totalExpense = expenseTransactions.map(\.amount).reduce(0, +)
            let totalIncome = transactions.filter { $0.type == .income }.map(\.amount).reduce(0, +)
            let largestExpense = expenseTransactions.max(by: { $0.amount < $1.amount })

            var generatedInsights: [AIInsight] = []

            if totalExpense > 0 {
                let savingsRate = totalIncome == 0 ? 0 : Double(totalIncome - totalExpense) / Double(totalIncome)
                generatedInsights.append(
                    AIInsight(
                        title: "Savings Rate",
                        detail: "Current savings rate is \(formatPercentage(savingsRate)). Aim for 20%+ to stay on track.",
                        icon: "target",
                        colorHex: "#4ADE80"
                    )
                )
            }

            if let largestExpense {
                generatedInsights.append(
                    AIInsight(
                        title: "Largest recent expense",
                        detail: "Your biggest spend was \(formatCurrency(largestExpense.amount)) on \(largestExpense.date.formatted(.dateTime.month().day())). Consider reviewing this category.",
                        icon: "exclamationmark.triangle",
                        colorHex: "#F97316"
                    )
                )
            }

            let budgetsOver = budgets.filter { budget in
                let spent = budgetService.spentAmount(for: budget, transactions: transactions)
                return spent > budget.amount
            }

            budgetsOver.forEach { budget in
                let spent = budgetService.spentAmount(for: budget, transactions: transactions)
                generatedInsights.append(
                    AIInsight(
                        title: "Budget exceeded",
                        detail: "Budget for \(budget.categoryId?.uuidString ?? "category") is over by \(formatCurrency(spent - budget.amount)). Review upcoming purchases.",
                        icon: "chart.pie.fill",
                        colorHex: "#EF4444"
                    )
                )
            }

            if generatedInsights.isEmpty {
                generatedInsights.append(
                    AIInsight(
                        title: "Keep going!",
                        detail: "Your finances look balanced. Add more data or budgets for deeper insights.",
                        icon: "sparkles",
                        colorHex: "#6366F1"
                    )
                )
            }

            insights = generatedInsights
        } catch {
            // non-fatal insight error
        }
    }

    private func formatCurrency(_ amount: Int) -> String {
        let value = Double(amount) / 100.0
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }

    private func formatPercentage(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .percent
        formatter.maximumFractionDigits = 1
        return formatter.string(from: NSNumber(value: value)) ?? "0%"
    }

    private func handle(_ error: Error) {
        let appError = aiService.supabaseService.handle(error)
        errorMessage = appError.localizedDescription
    }
}

