import SwiftUI
import SwiftData

struct TransactionListView: View {
    @Environment(\.modelContext) private var modelContext

    @StateObject private var viewModel = TransactionListViewModel()
    @State private var showAddSheet = false
    @State private var selectedTransaction: Transaction?
    @State private var showEditSheet = false
    @State private var hasConfigured = false

    let userId: UUID

    var body: some View {
        List {
            overviewSection
            filterSection

            Section {
                if viewModel.filteredTransactions().isEmpty {
                    emptyState
                } else {
                    ForEach(viewModel.filteredTransactions()) { transaction in
                        TransactionRow(
                            transaction: transaction,
                            categoryName: viewModel.categoryName(for: transaction.categoryId),
                            categoryIcon: viewModel.categoryIcon(for: transaction.categoryId),
                            categoryColor: viewModel.categoryColor(for: transaction.categoryId)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedTransaction = transaction
                            showEditSheet = true
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                Task { await viewModel.delete(transaction) }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            } header: {
                Text("Transactions")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Transactions")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddSheet = true
                } label: {
                    Label("Add", systemImage: "plus")
                }
            }
        }
        .onAppear(perform: configure)
        .refreshable {
            await viewModel.fetchAll()
        }
    private func configure() {
        guard !hasConfigured else { return }
        viewModel.configure(userId: userId, context: modelContext)
        viewModel.onAppear()
        hasConfigured = true
    }
        .sheet(isPresented: $showAddSheet) {
            NavigationStack {
                AddTransactionView(
                    viewModel: viewModel,
                    userId: userId
                )
            }
        }
        .sheet(isPresented: $showEditSheet) {
            if let transaction = selectedTransaction {
                NavigationStack {
                    EditTransactionView(
                        viewModel: viewModel,
                        transaction: transaction
                    )
                }
            }
        }
        .alert(
            "Something went wrong",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var overviewSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Total Balance")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(formattedBalance())
                            .font(.title2.bold())
                    }
                    Spacer()
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.title3)
                        .foregroundStyle(.tint)
                }

                HStack {
                    summaryPill(
                        title: "Income",
                        amount: totalAmount(for: .income),
                        color: .green,
                        isExpense: false
                    )
                    summaryPill(
                        title: "Expense",
                        amount: totalAmount(for: .expense),
                        color: .red,
                        isExpense: true
                    )
                }
            }
            .padding(.vertical, 6)
        }
    }

    private var filterSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                Picker("Type Filter", selection: $viewModel.filterType) {
                    Text("All").tag(TransactionType?.none)
                    ForEach(TransactionType.allCases, id: \.self) { type in
                        Text(type == .income ? "Income" : "Expense")
                            .tag(TransactionType?.some(type))
                    }
                }
                .pickerStyle(.segmented)

                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search notes or categories", text: $viewModel.searchQuery)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )
            }
            .padding(.vertical, 4)
        }
    }

    private func summaryPill(title: String, amount: Int, color: Color, isExpense: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(formatAmount(amount, isExpense: isExpense))
                .font(.headline)
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func formattedBalance() -> String {
        let income = totalAmount(for: .income)
        let expense = totalAmount(for: .expense)
        let balance = income - expense
        return formatSignedAmount(balance)
    }

    private func totalAmount(for type: TransactionType) -> Int {
        viewModel.transactions
            .filter { $0.type == type }
            .map(\.amount)
            .reduce(0, +)
    }

    private func formatAmount(_ amount: Int, isExpense: Bool) -> String {
        let cents = isExpense ? -abs(amount) : abs(amount)
        let value = Double(cents) / 100.0
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }

    private func formatSignedAmount(_ amount: Int) -> String {
        let value = Double(amount) / 100.0
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("No transactions yet")
                .font(.headline)
            Text("Add your first income or expense to see it here.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.vertical, 24)
    }
}

private struct TransactionRow: View {
    let transaction: Transaction
    let categoryName: String
    let categoryIcon: String
    let categoryColor: Color

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(categoryColor.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: categoryIcon)
                    .foregroundStyle(categoryColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(categoryName)
                    .font(.headline)
                if let note = transaction.note, !note.isEmpty {
                    Text(note)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Text(transaction.date, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(formattedAmount())
                .font(.headline)
                .foregroundStyle(transaction.type == .income ? Color.green : Color.red)
        }
        .padding(.vertical, 6)
    }

    private func formattedAmount() -> String {
        let cents = transaction.type == .expense ? -abs(transaction.amount) : abs(transaction.amount)
        let value = Double(cents) / 100.0
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }
}

#Preview {
    NavigationStack {
        TransactionListView(userId: UUID())
    }
    .modelContainer(for: [Transaction.self, Category.self], inMemory: true)
}

