import SwiftUI

struct MainTabView: View {
    let userId: UUID
    let onLogout: () -> Void

    var body: some View {
        TabView {
            NavigationStack {
                DashboardView(userId: userId)
            }
            .tabItem {
                Label("Dashboard", systemImage: "rectangle.grid.2x2.fill")
            }

            NavigationStack {
                TransactionListView(userId: userId)
            }
            .tabItem {
                Label("Transactions", systemImage: "list.bullet.rectangle")
            }

            NavigationStack {
                BudgetView(userId: userId)
            }
            .tabItem {
                Label("Budgets", systemImage: "chart.pie")
            }

            NavigationStack {
                AIScreenView(userId: userId)
            }
            .tabItem {
                Label("AI Coach", systemImage: "sparkles")
            }

            NavigationStack {
                SettingsView(userId: userId, onLogout: onLogout)
            }
            .tabItem {
                Label("Settings", systemImage: "gear")
            }
        }
    }
}

#Preview {
    MainTabView(userId: UUID(), onLogout: {})
        .environmentObject(ToastManager())
}

