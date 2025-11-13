import SwiftUI
import SwiftData
import Combine

struct BudgetView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var toastManager: ToastManager
    @StateObject private var viewModel = BudgetViewModel()

    let userId: UUID

    @State private var showEditor = false
    @State private var selectedBudget: Budget?
    @State private var hasConfigured = false
    @State private var warnedBudgetIds: Set<UUID> = []

    var body: some View {
        List {
            if viewModel.summaries().isEmpty {
                Section {
                    emptyState
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            } else {
                ForEach(viewModel.summaries()) { summary in
                    BudgetRow(summary: summary, formattedCurrency: viewModel.formattedCurrency)
                        .onTapGesture {
                            if let budget = viewModel.budgets.first(where: { $0.id == summary.id }) {
                                selectedBudget = budget
                                showEditor = true
                            }
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                if let budget = viewModel.budgets.first(where: { $0.id == summary.id }) {
                                    Task { await viewModel.delete(budget) }
                                }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Budgets")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    selectedBudget = nil
                    showEditor = true
                } label: {
                    Label("Add", systemImage: "plus.circle.fill")
                }
            }
        }
        .onAppear(perform: configureIfNeeded)
        .refreshable {
            await viewModel.refresh()
            evaluateBudgetWarnings()
        }
        .onReceive(viewModel.$budgets) { _ in
            evaluateBudgetWarnings()
        }
        .onReceive(viewModel.$transactions) { _ in
            evaluateBudgetWarnings()
        }
        .sheet(isPresented: $showEditor) {
            NavigationStack {
                BudgetEditorView(
                    viewModel: viewModel,
                    userId: userId,
                    budget: selectedBudget
                )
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

    private func configureIfNeeded() {
        guard !hasConfigured else { return }
        viewModel.configure(userId: userId, context: modelContext)
        hasConfigured = true
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.pie.fill")
                .font(.title)
                .foregroundStyle(.secondary)
            Text("Create your first budget")
                .font(.headline)
            Text("Budgets help control your spending. Set a monthly limit and track progress automatically.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 32)
    }

    private func evaluateBudgetWarnings() {
        let summaries = viewModel.summaries()
        for summary in summaries {
            let percentage = Int(summary.progress * 100)
            if summary.progress >= 1.0, !warnedBudgetIds.contains(summary.id) {
                warnedBudgetIds.insert(summary.id)
                toastManager.show(
                    ToastItem(
                        title: "Budget exceeded",
                        message: "\(summary.categoryName) is over budget by \(viewModel.formattedCurrency(summary.spent - summary.amount)).",
                        style: .error
                    )
                )
            } else if summary.progress >= 0.8, percentage < 100, !warnedBudgetIds.contains(summary.id) {
                warnedBudgetIds.insert(summary.id)
                toastManager.show(
                    ToastItem(
                        title: "Budget warning",
                        message: "\(summary.categoryName) budget is \(percentage)% used.",
                        style: .warning
                    )
                )
            }
        }
    }
}

private struct BudgetRow: View {
    let summary: BudgetSummary
    let formattedCurrency: (Int) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(summary.categoryName)
                        .font(.headline)
                    Text("\(summary.startDate.formatted(.dateTime.month().day())) – \(summary.endDate.formatted(.dateTime.month().day()))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(formattedCurrency(summary.remaining))
                        .font(.headline)
                    Text("Remaining")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            ProgressView(value: min(summary.progress, 1.0))
                .progressViewStyle(.linear)
                .tint(color(for: summary.progress))

            HStack {
                Label("\(formattedCurrency(summary.spent)) spent", systemImage: "arrow.up.circle")
                    .font(.caption)

                Spacer()

                Text("\(Int(summary.progress * 100))% used")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(color(for: summary.progress))
            }
        }
        .padding(.vertical, 8)
    }

    private func color(for progress: Double) -> Color {
        switch progress {
        case 0..<0.6:
            return .green
        case 0.6..<0.8:
            return .orange
        default:
            return .red
        }
    }
}

#Preview {
    NavigationStack {
        BudgetView(userId: UUID())
    }
    .modelContainer(
        for: [Budget.self, Transaction.self, Category.self],
        inMemory: true
    )
    .environmentObject(ToastManager())
}

