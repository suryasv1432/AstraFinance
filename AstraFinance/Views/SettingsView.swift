import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @StateObject private var viewModel = SettingsViewModel()
    @AppStorage("com.astra.finance.theme") private var storedTheme: String = ThemeOption.system.rawValue
    @State private var selectedTheme: ThemeOption = .system
    @State private var selectedCurrency: String = "USD"
    @State private var selectedLocale: String = "en-US"

    let userId: UUID
    let onLogout: () -> Void

    @State private var hasConfigured = false

    private let currencies = ["USD", "EUR", "GBP", "JPY", "CAD", "AUD"]
    private let locales = ["en-US", "en-GB", "fr-FR", "de-DE", "es-ES", "ja-JP"]

    var body: some View {
        Form {
            appearanceSection
            preferencesSection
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
    }

    private var appearanceSection: some View {
        Section(header: Text("Appearance")) {
            Picker("Theme", selection: $selectedTheme) {
                ForEach(ThemeOption.allCases) { theme in
                    Text(theme.description).tag(theme)
                }
            }
            .onChange(of: selectedTheme) { _, newTheme in
                storedTheme = newTheme.rawValue
                Task { await viewModel.updateTheme(newTheme) }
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
        selectedTheme = ThemeOption(rawValue: storedTheme) ?? .system
        viewModel.configure(userId: userId)
        hasConfigured = true
        Task {
            await viewModel.fetchSettings()
            if let settings = viewModel.settings {
                selectedTheme = ThemeOption(rawValue: settings.theme.rawValue) ?? .system
                selectedCurrency = settings.currency
                selectedLocale = settings.locale
                storedTheme = selectedTheme.rawValue
            }
        }
    }
}

#Preview {
    SettingsView(
        userId: UUID(),
        onLogout: {}
    )
}

