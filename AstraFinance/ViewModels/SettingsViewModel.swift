import Foundation
import SwiftUI
import Supabase

enum ThemeOption: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }
    var description: String {
        switch self {
        case .system: return "Match System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

@MainActor
final class SettingsViewModel: ObservableObject {
    private enum Constants {
        static let themeStorageKey = "com.astra.finance.theme"
    }

    @Published var settings: UserSettings?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var showDeletionConfirmation = false

    private let supabase: SupabaseService
    private var currentUserId: UUID?

    init(supabaseService: SupabaseService = .shared) {
        self.supabase = supabaseService
    }

    func configure(userId: UUID) {
        guard currentUserId != userId else { return }
        currentUserId = userId
        Task {
            await fetchSettings()
        }
    }

    func fetchSettings() async {
        guard let userId = currentUserId else { return }

        isLoading = true
        errorMessage = nil

        do {
            let response = try await supabase.client.database
                .from("user_settings")
                .select()
                .eq("user_id", value: userId.uuidString)
                .maybeSingle()
                .execute()

            if let existing: UserSettings = response.value {
                settings = existing
                UserDefaults.standard.set(existing.theme.rawValue, forKey: Constants.themeStorageKey)
            } else {
                let newSettings = UserSettings(userId: userId)
                try await upsertSettings(newSettings)
                settings = newSettings
            }
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func updateTheme(_ theme: ThemeOption) async {
        guard var current = settings else { return }
        current.theme = ThemePreference(rawValue: theme.rawValue) ?? .system
        UserDefaults.standard.set(theme.rawValue, forKey: Constants.themeStorageKey)
        await upsertSettings(current)
    }

    func updateCurrency(_ currency: String) async {
        guard var current = settings else { return }
        current.currency = currency
        await upsertSettings(current)
    }

    func updateLocale(_ locale: String) async {
        guard var current = settings else { return }
        current.locale = locale
        await upsertSettings(current)
    }

    func logout() async {
        isLoading = true
        errorMessage = nil
        do {
            try await supabase.client.auth.signOut()
        } catch {
            handle(error)
        }
        isLoading = false
    }

    func deleteAccount() async {
        guard let userId = currentUserId else { return }
        isLoading = true
        errorMessage = nil

        do {
            try await supabase.client.auth.admin.deleteUser(userId.uuidString)
            settings = nil
            currentUserId = nil
        } catch {
            handle(error)
        }

        isLoading = false
    }

    private func upsertSettings(_ newSettings: UserSettings) async {
        isLoading = true
        errorMessage = nil

        do {
            settings = try await supabase.client.database
                .from("user_settings")
                .upsert(newSettings, returning: .representation)
                .single()
                .execute()
                .value
        } catch {
            handle(error)
        }

        isLoading = false
    }

    private func handle(_ error: Error) {
        let appError = supabase.handle(error)
        errorMessage = appError.localizedDescription
    }
}

