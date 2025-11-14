import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @StateObject private var viewModel = SettingsViewModel()
    @StateObject private var themeManager = ThemeManager.shared
    @StateObject private var featureGate = FeatureGate.shared
    @AppStorage("com.astra.finance.theme") private var storedTheme: String = ThemeOption.system.rawValue
    @State private var selectedThemeString: String = ThemeOption.system.rawValue
    @State private var selectedCurrency: String = "USD"
    @State private var selectedLocale: String = "en-US"
    @State private var showPaywall = false
    @State private var showBackupOptions = false
    @State private var isBackingUp = false
    @State private var backupError: String?

    let userId: UUID
    let onLogout: () -> Void

    @State private var hasConfigured = false

    private let currencies = ["USD", "EUR", "GBP", "JPY", "CAD", "AUD"]
    private let locales = ["en-US", "en-GB", "fr-FR", "de-DE", "es-ES", "ja-JP"]

    var body: some View {
        Form {
            appearanceSection
            preferencesSection
            if featureGate.currentTier == .premium {
                backupSection
            }
            accountSection
            dangerZoneSection
        }
        .navigationTitle("Settings")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if viewModel.isLoading {
                    ProgressView()
                }
            }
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
        .confirmationDialog(
            "Delete account?",
            isPresented: $viewModel.showDeletionConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Account", role: .destructive) {
                Task {
                    await viewModel.deleteAccount()
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This will permanently delete your account and data. This action cannot be undone.")
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView(userId: userId.uuidString)
        }
        .confirmationDialog(
            "Restore Backup",
            isPresented: $showBackupOptions,
            titleVisibility: .visible
        ) {
            Button("From Cloud") {
                Task {
                    await handleRestoreFromCloud()
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Choose a backup source to restore your data.")
        }
        .alert("Backup Error", isPresented: Binding(
            get: { backupError != nil },
            set: { if !$0 { backupError = nil } }
        )) {
            Button("OK", role: .cancel) { backupError = nil }
        } message: {
            Text(backupError ?? "")
        }
    }

    private var appearanceSection: some View {
        Section(header: Text("Appearance")) {
            Picker("Theme", selection: $selectedThemeString) {
                // Free themes
                ForEach(ThemeOption.allCases) { theme in
                    Text(theme.description).tag(theme.rawValue)
                }
                
                // Premium themes (only shown if premium)
                if featureGate.currentTier == .premium {
                    ForEach(PremiumTheme.allCases) { theme in
                        HStack {
                            Text(theme.name)
                            Spacer()
                            Image(systemName: "sparkles")
                                .foregroundStyle(theme.accentColor)
                        }
                        .tag(theme.rawValue)
                    }
                }
            }
            .onChange(of: selectedThemeString) { _, newValue in
                storedTheme = newValue
                
                // Handle premium theme selection
                if let premiumTheme = PremiumTheme(rawValue: newValue) {
                    themeManager.setPremiumTheme(premiumTheme)
                } else if let themeOption = ThemeOption(rawValue: newValue) {
                    Task { await viewModel.updateTheme(themeOption) }
                }
            }
            
            if featureGate.currentTier != .premium {
                HStack {
                    Text("Premium Themes")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Upgrade") {
                        showPaywall = true
                    }
                    .font(.caption)
                }
            }
        }
    }

    private var preferencesSection: some View {
        Section(header: Text("Preferences")) {
            Picker("Currency", selection: $selectedCurrency) {
                ForEach(currencies, id: \.self) { currency in
                    Text(currency).tag(currency)
                }
            }
            .onChange(of: selectedCurrency) { _, newCurrency in
                Task { await viewModel.updateCurrency(newCurrency) }
            }

            Picker("Locale", selection: $selectedLocale) {
                ForEach(locales, id: \.self) { locale in
                    Text(locale).tag(locale)
                }
            }
            .onChange(of: selectedLocale) { _, newLocale in
                Task { await viewModel.updateLocale(newLocale) }
            }
        }
    }
    
    private var backupSection: some View {
        Section(header: Text("Cloud Backup")) {
            Button {
                Task {
                    await handleBackup()
                }
            } label: {
                HStack {
                    Label("Backup to Cloud", systemImage: "icloud.and.arrow.up")
                    if isBackingUp {
                        Spacer()
                        ProgressView()
                    }
                }
            }
            .disabled(isBackingUp)
            
            Button {
                showBackupOptions = true
            } label: {
                Label("Restore from Backup", systemImage: "icloud.and.arrow.down")
            }
            
            if let error = backupError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        } footer: {
            Text("Premium feature: Backup your transactions, budgets, and categories to the cloud.")
        }
    }

    private var accountSection: some View {
        Section(header: Text("Account")) {
            VStack(alignment: .leading, spacing: 8) {
                Text("User ID")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(userId.uuidString)
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
            }

            Button(role: .destructive) {
                Task {
                    await viewModel.logout()
                    onLogout()
                    dismiss()
                }
            } label: {
                Text("Logout")
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }

    private var dangerZoneSection: some View {
        Section {
            Button(role: .destructive) {
                viewModel.showDeletionConfirmation = true
            } label: {
                Text("Delete Account")
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        } footer: {
            Text("Deleting your account will remove your data permanently. This action cannot be undone.")
                .font(.footnote)
        }
    }

    private func configure() {
        guard !hasConfigured else { return }
        selectedThemeString = storedTheme
        viewModel.configure(userId: userId)
        hasConfigured = true
        Task {
            await viewModel.fetchSettings()
            if let settings = viewModel.settings {
                selectedThemeString = settings.theme.rawValue
                selectedCurrency = settings.currency
                selectedLocale = settings.locale
                storedTheme = selectedThemeString
            }
        }
    }
    
    private func handleBackup() async {
        isBackingUp = true
        backupError = nil
        
        do {
            let backupService = CloudBackupService()
            let transactionService = TransactionService()
            let budgetService = BudgetService()
            
            let transactions = try await transactionService.fetchTransactions(for: userId)
            let budgets = try await budgetService.fetchBudgets(for: userId)
            
            // Fetch categories
            let categories: [Category] = try await SupabaseService.shared.client.database
                .from("categories")
                .select()
                .or("user_id.eq.\(userId.uuidString),user_id.is.null")
                .execute()
                .value
            
            let url = try await backupService.uploadBackup(
                userId: userId,
                transactions: transactions,
                budgets: budgets,
                categories: categories
            )
            
            backupError = nil
            // Show success message
            print("Backup successful: \(url)")
        } catch {
            if let featureError = error as? FeatureGateError {
                backupError = "Premium subscription required for cloud backup."
                showPaywall = true
            } else {
                backupError = error.localizedDescription
            }
        }
        
        isBackingUp = false
    }
    
    private func handleRestoreFromCloud() async {
        // This would typically show a list of available backups
        // For now, we'll show a placeholder
        backupError = "Restore from cloud feature coming soon. Select a backup file to restore."
    }
}

#Preview {
    SettingsView(
        userId: UUID(),
        onLogout: {}
    )
}

