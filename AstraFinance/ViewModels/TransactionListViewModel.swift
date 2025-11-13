import Foundation
import Combine
import SwiftData
import Supabase
import SwiftUI

@MainActor
final class TransactionListViewModel: ObservableObject {
    @Published private(set) var transactions: [Transaction] = []
    @Published private(set) var categories: [Category] = []
    @Published var filterType: TransactionType? = nil
    @Published var searchQuery: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let transactionService: TransactionService
    private let supabase: SupabaseService
    private var realtimeTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()
    private var currentUserId: UUID?
    private var modelContext: ModelContext?

    init(
        transactionService: TransactionService = TransactionService(),
        supabaseService: SupabaseService = .shared
    ) {
        self.transactionService = transactionService
        self.supabase = supabaseService
        observeSearch()
    }

    deinit {
        realtimeTask?.cancel()
        Task {
            try? await transactionService.unsubscribe()
        }
    }

    func configure(userId: UUID, context: ModelContext) {
        currentUserId = userId
        modelContext = context
        Task {
            await loadCachedData(in: context)
            await fetchAll()
            await observeRealtime()
        }
    }

    func onAppear() {
        Task { await fetchCategoriesIfNeeded() }
    }

    func fetchAll() async {
        guard let userId = currentUserId else { return }

        isLoading = true
        errorMessage = nil

        do {
            let remoteTransactions = try await transactionService.fetchTransactions(for: userId)
            transactions = remoteTransactions.sorted { $0.date > $1.date }
            if let context = modelContext {
                try transactionService.replaceCache(with: remoteTransactions, in: context)
            }

            let remoteCategories: [Category] = try await supabase.client.database
                .from("categories")
                .select()
                .or("user_id.eq.\(userId.uuidString),user_id.is.null")
                .order("name", ascending: true)
                .execute()
                .value

            categories = remoteCategories
            if let context = modelContext {
                try replaceCategoryCache(remoteCategories, in: context)
            }
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func add(_ transaction: Transaction) async {
        isLoading = true
        errorMessage = nil

        do {
            let created = try await transactionService.createTransaction(transaction)
            if let context = modelContext {
                try transactionService.cacheOrUpdate(created, in: context)
            }
            transactions.append(created)
            sortTransactions()
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func update(_ transaction: Transaction) async {
        isLoading = true
        errorMessage = nil

        do {
            let updated = try await transactionService.updateTransaction(transaction)
            if let context = modelContext {
                try transactionService.cacheOrUpdate(updated, in: context)
            }
            if let index = transactions.firstIndex(where: { $0.id == updated.id }) {
                transactions[index] = updated
            }
            sortTransactions()
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func delete(_ transaction: Transaction) async {
        isLoading = true
        errorMessage = nil

        do {
            try await transactionService.deleteTransaction(id: transaction.id)
            if let context = modelContext {
                try transactionService.removeCachedTransaction(id: transaction.id, in: context)
            }
            transactions.removeAll { $0.id == transaction.id }
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func filteredTransactions() -> [Transaction] {
        transactions
            .filter { transaction in
                guard searchQuery.isEmpty else {
                    let matchesNote = transaction.note?.localizedCaseInsensitiveContains(searchQuery) ?? false
                    let categoryName = categories.first(where: { $0.id == transaction.categoryId })?.name ?? ""
                    return matchesNote || categoryName.localizedCaseInsensitiveContains(searchQuery)
                }
                return true
            }
            .filter { transaction in
                guard let filterType else { return true }
                return transaction.type == filterType
            }
            .sorted { $0.date > $1.date }
    }

    func categoryName(for id: UUID?) -> String {
        guard let id,
              let category = categories.first(where: { $0.id == id }) else {
            return "Uncategorized"
        }
        return category.name
    }

    func categoryColor(for id: UUID?) -> Color {
        guard let id,
              let category = categories.first(where: { $0.id == id }),
              let hex = category.color else {
            return .accentColor
        }

        return Color(hex: hex) ?? .accentColor
    }

    func categoryIcon(for id: UUID?) -> String {
        guard let id,
              let category = categories.first(where: { $0.id == id }),
              let icon = category.icon,
              !icon.isEmpty else {
            return "circle"
        }
        return icon
    }

    // MARK: - Private Helpers

    private func handle(_ error: Error) {
        let appError = supabase.handle(error)
        errorMessage = appError.localizedDescription
    }

    private func loadCachedData(in context: ModelContext) async {
        do {
            let transactionDescriptor = FetchDescriptor<Transaction>()
            let cachedTransactions = try context.fetch(transactionDescriptor)
            self.transactions = cachedTransactions

            let categoryDescriptor = FetchDescriptor<Category>()
            let cachedCategories = try context.fetch(categoryDescriptor)
            self.categories = cachedCategories
        } catch {
            // non-fatal
        }
    }

    private func fetchCategoriesIfNeeded() async {
        guard let userId = currentUserId else { return }
        if !categories.isEmpty { return }

        do {
            let remoteCategories: [Category] = try await supabase.client.database
                .from("categories")
                .select()
                .or("user_id.eq.\(userId.uuidString),user_id.is.null")
                .order("name", ascending: true)
                .execute()
                .value
            categories = remoteCategories
            if let context = modelContext {
                try replaceCategoryCache(remoteCategories, in: context)
            }
        } catch {
            handle(error)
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

    private func observeSearch() {
        $searchQuery
            .debounce(for: .milliseconds(250), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }

    private func observeRealtime() async {
        guard let userId = currentUserId else { return }

        realtimeTask?.cancel()
        realtimeTask = Task { [weak self] in
            guard let self else { return }

            do {
                try await transactionService.subscribeToTransactions(for: userId) { [weak self] event in
                    guard let self else { return }
                    Task { @MainActor in
                        switch event.action {
                        case .insert, .update:
                            if let transaction = event.newRecord {
                                if let context = modelContext {
                                    try? transactionService.cacheOrUpdate(transaction, in: context)
                                }
                                if let index = transactions.firstIndex(where: { $0.id == transaction.id }) {
                                    transactions[index] = transaction
                                } else {
                                    transactions.insert(transaction, at: 0)
                                }
                                sortTransactions()
                            }
                        case .delete:
                            if let transaction = event.oldRecord {
                                if let context = modelContext {
                                    try? transactionService.removeCachedTransaction(id: transaction.id, in: context)
                                }
                                transactions.removeAll { $0.id == transaction.id }
                            }
                        default:
                            break
                        }
                    }
                }
            } catch {
                handle(error)
            }
        }
    }

    private func sortTransactions() {
        transactions.sort { first, second in
            if first.date == second.date {
                return first.createdAt > second.createdAt
            }
            return first.date > second.date
        }
    }
}

