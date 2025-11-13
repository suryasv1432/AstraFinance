import Foundation
import SwiftData

enum ThemePreference: String, Codable, CaseIterable {
    case system
    case light
    case dark
}

@Model
final class UserSettings: Identifiable, Codable {
    @Attribute(.unique) var id: UUID
    @Attribute(.unique) var userId: UUID
    var currency: String
    var locale: String
    var theme: ThemePreference

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case currency
        case locale
        case theme
    }

    init(
        id: UUID = UUID(),
        userId: UUID,
        currency: String = "USD",
        locale: String = "en-US",
        theme: ThemePreference = .system
    ) {
        self.id = id
        self.userId = userId
        self.currency = currency
        self.locale = locale
        self.theme = theme
    }

    required convenience init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        let userId = try container.decode(UUID.self, forKey: .userId)
        let currency = try container.decodeIfPresent(String.self, forKey: .currency) ?? "USD"
        let locale = try container.decodeIfPresent(String.self, forKey: .locale) ?? "en-US"
        let theme = try container.decodeIfPresent(ThemePreference.self, forKey: .theme) ?? .system

        self.init(
            id: id,
            userId: userId,
            currency: currency,
            locale: locale,
            theme: theme
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(userId, forKey: .userId)
        try container.encode(currency, forKey: .currency)
        try container.encode(locale, forKey: .locale)
        try container.encode(theme, forKey: .theme)
    }
}

