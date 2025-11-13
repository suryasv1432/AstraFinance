import SwiftUI

struct ContentView: View {
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var toastManager = ToastManager()

    @AppStorage("com.astra.finance.theme") private var storedTheme: String = ThemeOption.system.rawValue

    private var resolvedTheme: ColorScheme? {
        ThemeOption(rawValue: storedTheme)?.colorScheme
    }

    private var isRunningPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    var body: some View {
        Group {
            if authViewModel.isAuthenticated,
               let session = authViewModel.session {
                let userId = session.user.id
                MainTabView(
                    userId: userId,
                    onLogout: handleLogout
                )
            } else {
                LoginView(viewModel: authViewModel)
            }
        }
        .task {
            guard !isRunningPreview else { return }
            await authViewModel.autoLogin()
        }
        .toast(manager: toastManager)
        .preferredColorScheme(resolvedTheme)
        .environmentObject(toastManager)
    }

    private func handleLogout() {
        Task {
            await authViewModel.signOut()
        }
    }
}

#Preview {
    ContentView()
}

