import SwiftUI
import Charts
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var viewModel = DashboardViewModel()

    let userId: UUID

    @State private var hasConfigured = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                balanceCards
                categoryPieChart
                monthlyLineChart
                recentTransactions
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 24)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Dashboard")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    Button {
                        Task { await viewModel.refresh() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
        }
        .refreshable {
            await viewModel.refresh()
        }
        .onAppear(perform: configure)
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

    private func configure() {
        guard !hasConfigured else { return }
        viewModel.configure(userId: userId, context: modelContext)
        hasConfigured = true
    }

    private var balanceCards: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Current Balance")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(viewModel.formattedCurrency(viewModel.balance))
                        .font(.largeTitle.bold())
                        .foregroundStyle(viewModel.balance >= 0 ? .primary : .red)
                }
                Spacer()
                Image(systemName: "sparkles")
                    .font(.title2)
                    .foregroundStyle(.tint)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(.systemBackground))
                    .shadow(color: Color.black.opacity(0.05), radius: 16, x: 0, y: 8)
            )

            HStack(spacing: 16) {
                balanceTile(
                    title: "Total Income",
                    value: viewModel.totalIncome,
                    icon: "arrow.down.circle.fill",
                    color: .green
                )

                balanceTile(
                    title: "Total Expense",
                    value: viewModel.totalExpense,
                    icon: "arrow.up.circle.fill",
                    color: .red
                )
            }
        }
    }

    private func balanceTile(
        title: String,
        value: Int,
        icon: String,
        color: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Spacer()
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(viewModel.formattedCurrency(value))
                .font(.headline)
                .foregroundStyle(color)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.systemBackground))
                .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 6)
        )
    }

    private var categoryPieChart: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Spending by Category")
                        .font(.headline)
                    Text("Top categories for your expenses")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            if viewModel.categorySummaries.isEmpty {
                emptyChartState
            } else {
                Chart(viewModel.categorySummaries) { summary in
                    SectorMark(
                        angle: .value("Expense", summary.expenseAmount),
                        innerRadius: .ratio(0.55),
                        angularInset: 1.5
                    )
                    .cornerRadius(5)
                    .foregroundStyle(color(for: summary))
                }
                .frame(height: 240)

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(viewModel.categorySummaries) { summary in
                        HStack {
                            Circle()
                                .fill(color(for: summary))
                                .frame(width: 12, height: 12)
                            Text(summary.name)
                                .font(.subheadline)
                            Spacer()
                            Text(viewModel.formattedCurrency(summary.expenseAmount))
                                .font(.subheadline.weight(.semibold))
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(.systemBackground))
                .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 6)
        )
    }

    private var monthlyLineChart: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Monthly Trend")
                        .font(.headline)
                    Text("Income vs Expense performance")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            if viewModel.monthlySummaries.isEmpty {
                emptyChartState
            } else {
                Chart {
                    ForEach(viewModel.monthlySummaries) { summary in
                        LineMark(
                            x: .value("Month", summary.month, unit: .month),
                            y: .value("Income", Double(summary.totalIncome) / 100.0)
                        )
                        .foregroundStyle(Color.green)
                        .interpolationMethod(.catmullRom)

                        LineMark(
                            x: .value("Month", summary.month, unit: .month),
                            y: .value("Expense", Double(summary.totalExpense) / 100.0)
                        )
                        .foregroundStyle(Color.red)
                        .interpolationMethod(.catmullRom)
                    }
                }
                .frame(height: 260)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .month)) { value in
                        AxisGridLine()
                        AxisTick()
                        AxisValueLabel(format: .dateTime.month(.abbreviated))
                    }
                }
                .chartYAxis {
                    AxisMarks { value in
                        AxisGridLine()
                        AxisTick()
                        if let doubleValue = value.as(Double.self) {
                            AxisValueLabel(viewModel.formattedCurrency(Int(doubleValue * 100)))
                        }
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(.systemBackground))
                .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 6)
        )
    }

    private var recentTransactions: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Recent Transactions")
                .font(.headline)

            if viewModel.transactions.isEmpty {
                emptyChartState
            } else {
                VStack(spacing: 12) {
                    ForEach(viewModel.transactions.prefix(6)) { transaction in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(transaction.note ?? transaction.type.rawValue.capitalized)
                                    .font(.subheadline.weight(.semibold))
                                Text(transaction.date, format: .dateTime.month().day().year())
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(viewModel.formattedCurrency(transaction.type == .expense ? -abs(transaction.amount) : abs(transaction.amount)))
                                .font(.headline)
                                .foregroundStyle(transaction.type == .expense ? .red : .green)
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color(.secondarySystemBackground))
                        )
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(.systemBackground))
                .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 6)
        )
    }

    private var emptyChartState: some View {
        VStack(spacing: 12) {
            Image(systemName: "waveform.path.ecg")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text("Not enough data yet")
                .font(.subheadline.weight(.semibold))
            Text("Add more transactions to see insights here.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }

    private func color(for summary: CategorySummary) -> Color {
        let palette: [Color] = [
            .blue, .purple, .indigo, .cyan, .mint, .orange, .pink, .teal, .green, .red
        ]
        if let index = viewModel.categorySummaries.firstIndex(where: { $0.id == summary.id }) {
            return palette[index % palette.count]
        }
        return .blue
    }
}

#Preview {
    NavigationStack {
        DashboardView(userId: UUID())
    }
    .modelContainer(for: [Transaction.self], inMemory: true)
}

