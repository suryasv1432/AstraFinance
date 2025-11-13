import SwiftUI
import SwiftData

struct AddTransactionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @ObservedObject var viewModel: TransactionListViewModel
    let userId: UUID

    @State private var amountText: String = ""
    @State private var selectedType: TransactionType = .expense
    @State private var selectedCategoryId: UUID?
    @State private var selectedDate: Date = Date()
    @State private var note: String = ""
    @State private var showValidationError: Bool = false

    private var amountValueInMinorUnits: Int {
        let sanitized = amountText.replacingOccurrences(of: ",", with: ".")
        if let value = Double(sanitized) {
            return Int((value * 100).rounded())
        }
        return 0
    }

    private var isValid: Bool {
        amountValueInMinorUnits > 0
    }

    var body: some View {
        Form {
            Section(header: Text("Amount")) {
                TextField("0.00", text: $amountText)
                    .keyboardType(.decimalPad)
                    .onChange(of: amountText) { _, newValue in
                        amountText = newValue.filter { "0123456789.,".contains($0) }
                    }
                Picker("Type", selection: $selectedType) {
                    ForEach(TransactionType.allCases, id: \.self) { type in
                        Text(type == .income ? "Income" : "Expense")
                            .tag(type)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section(header: Text("Details")) {
                Picker("Category", selection: $selectedCategoryId) {
                    Text("Uncategorized").tag(UUID?.none)
                    ForEach(viewModel.categories) { category in
                        Text(category.name).tag(UUID?.some(category.id))
                    }
                }

                DatePicker("Date", selection: $selectedDate, displayedComponents: .date)

                TextField("Note (optional)", text: $note, axis: .vertical)
                    .lineLimit(1...3)
            }

            if let message = viewModel.errorMessage, !message.isEmpty {
                Section {
                    Text(message)
                        .foregroundStyle(.red)
                }
            }

            if showValidationError && !isValid {
                Section {
                    Text("Enter a valid amount greater than zero.")
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Add Transaction")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(viewModel.isLoading)
            }
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
        .onAppear {
            amountText = ""
            selectedType = .expense
            selectedCategoryId = nil
            selectedDate = Date()
            note = ""
            showValidationError = false
            viewModel.errorMessage = nil
        }
    }

    private func save() {
        guard isValid else {
            showValidationError = true
            return
        }

        showValidationError = false
        let transaction = Transaction(
            userId: userId,
            amount: amountValueInMinorUnits,
            categoryId: selectedCategoryId,
            type: selectedType,
            date: selectedDate,
            note: note.isEmpty ? nil : note
        )

        Task {
            await viewModel.add(transaction)
            dismiss()
        }
    }
}

#Preview {
    NavigationStack {
        AddTransactionView(
            viewModel: TransactionListViewModel(),
            userId: UUID()
        )
    }
    .modelContainer(for: Transaction.self, inMemory: true)
}

