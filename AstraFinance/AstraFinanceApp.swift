import SwiftUI
import SwiftData

@main
struct AstraFinanceApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [
            Transaction.self,
            Category.self,
            Budget.self,
            AIMessage.self,
            UserSettings.self
        ])
    }
}

