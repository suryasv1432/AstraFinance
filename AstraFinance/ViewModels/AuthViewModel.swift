import Foundation
import Supabase

@MainActor
final class AuthViewModel: ObservableObject {
    // MARK: - Published State
    @Published var email: String = ""
    @Published var password: String = ""
    @Published var confirmPassword: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var isAuthenticated: Bool = false
    @Published var session: Session?
    @Published var user: User?
    @Published var resetEmailSent: Bool = false

    // MARK: - Dependencies
    private let supabase: SupabaseService
    private let sessionStorageKey = "com.astra.finance.supabase.session"

    init(supabaseService: SupabaseService = .shared) {
        self.supabase = supabaseService
    }

    // MARK: - Computed Properties
    var canSubmitLogin: Bool {
        isValidEmail(email) && password.count >= 6 && !isLoading
    }

    var canSubmitSignup: Bool {
        canSubmitLogin && confirmPassword == password
    }

    var canSubmitReset: Bool {
        isValidEmail(email) && !isLoading
    }

    // MARK: - Public Actions
    func autoLogin() async {
        guard !isAuthenticated else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            if let stored = try loadStoredSession() {
                try await setSession(stored)
                return
            }

            if let currentSession = try await supabase.client.auth.session {
                persist(session: currentSession)
                apply(session: currentSession)
            }
        } catch {
            handle(error)
            clearPersistedSession()
        }
    }

    func signIn() async {
        guard validateLogin() else { return }

        isLoading = true
        errorMessage = nil

        do {
            let response = try await supabase.client.auth.signIn(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password
            )

            guard let session = response.session else {
                throw AppError.api("Unable to start session. Please try again.")
            }

            persist(session: session)
            apply(session: session)
            clearCredentials()
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func signUp() async {
        guard validateSignup() else { return }

        isLoading = true
        errorMessage = nil

        do {
            let response = try await supabase.client.auth.signUp(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password
            )

            guard let session = response.session else {
                throw AppError.api("Verification email sent. Please confirm your email to continue.")
            }

            persist(session: session)
            apply(session: session)
            clearCredentials()
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func sendPasswordReset() async {
        guard validateReset() else { return }

        isLoading = true
        errorMessage = nil
        resetEmailSent = false

        do {
            try await supabase.client.auth.resetPasswordForEmail(
                email.trimmingCharacters(in: .whitespacesAndNewlines),
                redirectTo: nil
            )
            resetEmailSent = true
        } catch {
            handle(error)
        }

        isLoading = false
    }

    func signOut() async {
        isLoading = true
        errorMessage = nil
        resetEmailSent = false

        do {
            try await supabase.client.auth.signOut()
        } catch {
            handle(error)
        }

        session = nil
        user = nil
        isAuthenticated = false
        clearPersistedSession()
        isLoading = false
    }

    // MARK: - Validation
    @discardableResult
    private func validateLogin() -> Bool {
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Email is required."
            return false
        }

        guard isValidEmail(email) else {
            errorMessage = "Enter a valid email address."
            return false
        }

        guard password.count >= 6 else {
            errorMessage = "Password must be at least 6 characters."
            return false
        }

        return true
    }

    @discardableResult
    private func validateSignup() -> Bool {
        guard validateLogin() else { return false }

        guard password == confirmPassword else {
            errorMessage = "Passwords do not match."
            return false
        }

        return true
    }

    @discardableResult
    private func validateReset() -> Bool {
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Email is required."
            return false
        }

        guard isValidEmail(email) else {
            errorMessage = "Enter a valid email address."
            return false
        }

        return true
    }

    // MARK: - Session Persistence
    private func setSession(_ session: Session) async throws {
        let response = try await supabase.client.auth.setSession(
            accessToken: session.accessToken,
            refreshToken: session.refreshToken
        )

        if let refreshed = response.session {
            persist(session: refreshed)
            apply(session: refreshed)
        } else {
            persist(session: session)
            apply(session: session)
        }
    }

    private func persist(session: Session) {
        do {
            let data = try JSONEncoder().encode(session)
            UserDefaults.standard.set(data, forKey: sessionStorageKey)
        } catch {
            // Non-fatal: log error for debugging if needed
        }
    }

    private func loadStoredSession() throws -> Session? {
        guard let data = UserDefaults.standard.data(forKey: sessionStorageKey) else {
            return nil
        }
        return try JSONDecoder().decode(Session.self, from: data)
    }

    private func clearPersistedSession() {
        UserDefaults.standard.removeObject(forKey: sessionStorageKey)
    }

    private func apply(session: Session) {
        self.session = session
        self.user = session.user
        self.isAuthenticated = true
    }

    private func clearCredentials() {
        password = ""
        confirmPassword = ""
    }

    private func handle(_ error: Error) {
        let appError = supabase.handle(error)
        errorMessage = appError.localizedDescription
    }

    // MARK: - Helpers
    private func isValidEmail(_ value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        let regex = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return NSPredicate(format: "SELF MATCHES %@", regex).evaluate(with: trimmed)
    }
}

