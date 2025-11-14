import Foundation
import SwiftUI
import Combine

/// Premium theme options
enum PremiumTheme: String, CaseIterable, Identifiable {
    case emerald
    case midnight
    case sunset
    
    var id: String { rawValue }
    
    var name: String {
        switch self {
        case .emerald: return "Emerald"
        case .midnight: return "Midnight"
        case .sunset: return "Sunset"
        }
    }
    
    var description: String {
        switch self {
        case .emerald: return "Fresh green tones"
        case .midnight: return "Deep blue darkness"
        case .sunset: return "Warm orange glow"
        }
    }
    
    /// Primary accent color for the theme
    var accentColor: Color {
        switch self {
        case .emerald: return Color(red: 0.0, green: 0.7, blue: 0.4)
        case .midnight: return Color(red: 0.1, green: 0.2, blue: 0.4)
        case .sunset: return Color(red: 1.0, green: 0.5, blue: 0.2)
        }
    }
    
    /// Background gradient colors
    var gradientColors: [Color] {
        switch self {
        case .emerald:
            return [
                Color(red: 0.9, green: 1.0, blue: 0.9),
                Color(red: 0.7, green: 0.95, blue: 0.8)
            ]
        case .midnight:
            return [
                Color(red: 0.1, green: 0.15, blue: 0.25),
                Color(red: 0.05, green: 0.1, blue: 0.2)
            ]
        case .sunset:
            return [
                Color(red: 1.0, green: 0.9, blue: 0.8),
                Color(red: 1.0, green: 0.7, blue: 0.5)
            ]
        }
    }
}

/// Manager for theme preferences including premium themes
@MainActor
final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()
    
    @Published private(set) var selectedPremiumTheme: PremiumTheme?
    
    private let featureGate = FeatureGate.shared
    private let premiumThemeKey = "com.astra.finance.premium.theme"
    
    private init() {
        loadPremiumTheme()
        observePremiumStatus()
    }
    
    /// Gets all available theme options based on subscription tier
    /// - Returns: Array of ThemeOption (free) or ThemeOption + PremiumTheme (premium)
    func availableThemes() -> [Any] {
        let freeThemes: [ThemeOption] = [.system, .light, .dark]
        
        if featureGate.currentTier == .premium {
            return freeThemes + PremiumTheme.allCases
        }
        
        return freeThemes
    }
    
    /// Checks if a theme is premium
    /// - Parameter theme: Theme identifier (ThemeOption or PremiumTheme rawValue)
    /// - Returns: True if theme is premium
    func isPremiumTheme(_ theme: String) -> Bool {
        return PremiumTheme(rawValue: theme) != nil
    }
    
    /// Sets the selected premium theme
    /// - Parameter theme: Premium theme to select
    func setPremiumTheme(_ theme: PremiumTheme) {
        guard featureGate.currentTier == .premium else { return }
        selectedPremiumTheme = theme
        UserDefaults.standard.set(theme.rawValue, forKey: premiumThemeKey)
    }
    
    /// Gets the current premium theme
    /// - Returns: PremiumTheme if set, nil otherwise
    func getPremiumTheme() -> PremiumTheme? {
        return selectedPremiumTheme
    }
    
    /// Applies premium theme styling to a view
    /// - Parameter theme: Premium theme to apply
    /// - Returns: View modifier for theme styling
    func applyPremiumTheme(_ theme: PremiumTheme) -> some ViewModifier {
        PremiumThemeModifier(theme: theme)
    }
    
    private func loadPremiumTheme() {
        if let themeString = UserDefaults.standard.string(forKey: premiumThemeKey),
           let theme = PremiumTheme(rawValue: themeString) {
            selectedPremiumTheme = theme
        }
    }
    
    private func observePremiumStatus() {
        featureGate.$currentTier
            .sink { [weak self] tier in
                if tier != .premium {
                    self?.selectedPremiumTheme = nil
                    UserDefaults.standard.removeObject(forKey: self?.premiumThemeKey ?? "")
                }
            }
            .store(in: &cancellables)
    }
    
    private var cancellables = Set<AnyCancellable>()
}

/// View modifier for applying premium theme styling
private struct PremiumThemeModifier: ViewModifier {
    let theme: PremiumTheme
    
    func body(content: Content) -> some View {
        content
            .tint(theme.accentColor)
            .background(
                LinearGradient(
                    colors: theme.gradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }
}

