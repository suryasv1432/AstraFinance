import SwiftUI

struct BudgetEditorView: View {
    @Environment(\.dismiss) private var dismiss

    @ObservedObject var viewModel: BudgetViewModel
    let userId: UUID
    var budget: Budget?

    @State private var categoryId: UUID?
    @State private var amountText: String = ""
    @State private var startDate: Date = Date()
    @State private var endDate: Date = Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date()
    @State private var isLoading: Bool = false
    @State private var showValidationError: Bool = false

    private var amountInCents: Int {
        let sanitized = amountText.replacingOccurrences(of: ",", with: ".")
        if let value = Double(sanitized) {
            return Int((value * 100).rounded())
        }
        return 0
    }

    private var isValid: Bool {
        amountInCents > 0 && startDate <= endDate
    }

    var body: some View {
        Form {
            Section(header: Text("Category")) {
                Picker("Category", selection: $categoryId) {
                    Text("All Spending").tag(UUID?.none)
                    ForEach(viewModel.categoryOptions()) { category in
                        Text(category.name).tag(UUID?.some(category.id))
                    }
                }
            }

            Section(header: Text("Budget")) {
                TextField("Amount", text: $amountText)
                    .keyboardType(.decimalPad)
                    .onChange(of: amountText) { _, newValue in
                        amountText = newValue.filter { "0123456789.,".contains($0) }
                    }
                DatePicker("Start Date", selection: $startDate, displayedComponents: .date)
                DatePicker("End Date", selection: $endDate, displayedComponents: .date)
            }

            if showValidationError && !isValid {
                Section {
                    Text("Enter a valid amount and ensure the end date is after the start date.")
                        .foregroundStyle(.red)
                }
            }

            if let message = viewModel.errorMessage, !message.isEmpty {
                Section {
                    Text(message)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle(budget == nil ? "New Budget" : "Edit Budget")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", action: save)
                    .disabled(isLoading)
            }
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
        .onAppear(perform: populateForm)
    }

    private func populateForm() {
        if let budget {
            categoryId = budget.categoryId
            amountText = String(format: "%.2f", Double(budget.amount) / 100.0)
            startDate = budget.startDate
            endDate = budget.endDate
        } else {
            categoryId = nil
            amountText = ""
            startDate = Date()
            endDate = Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date()
        }
        viewModel.errorMessage = nil
        showValidationError = false
    }

    private func save() {
        guard isValid else {
            showValidationError = true
            return
        }
        showValidationError = false
        isLoading = true

        Task {
            if let budget {
                budget.categoryId = categoryId
                budget.amount = amountInCents
                budget.startDate = startDate
                budget.endDate = endDate
                await viewModel.update(budget)
            } else {
                let newBudget = Budget(
                    userId: userId,
                    categoryId: categoryId,
                    amount: amountInCents,
                    startDate: startDate,
                    endDate: endDate
                )
                await viewModel.add(newBudget)
            }

            isLoading = false
            if viewModel.errorMessage == nil {
                dismiss()
            }
        }
    }
}

#Preview {
    BudgetEditorView(
        viewModel: BudgetViewModel(),
        userId: UUID(),
        budget: nil
    )
}

