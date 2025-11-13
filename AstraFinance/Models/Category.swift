import Foundation
import SwiftData

@Model
final class Category: Identifiable, Codable {
    @Attribute(.unique) var id: UUID
    var userId: UUID?
    var name: String
    var icon: String?
    var color: String?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case name
        case icon
        case color
    }

    init(
        id: UUID = UUID(),
        userId: UUID? = nil,
        name: String,
        icon: String? = nil,
        color: String? = nil
    ) {
        self.id = id
        self.userId = userId
        self.name = name
        self.icon = icon
        self.color = color
    }

    required convenience init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        let userId = try container.decodeIfPresent(UUID.self, forKey: .userId)
        let name = try container.decode(String.self, forKey: .name)
        let icon = try container.decodeIfPresent(String.self, forKey: .icon)
        let color = try container.decodeIfPresent(String.self, forKey: .color)

        self.init(
            id: id,
            userId: userId,
            name: name,
            icon: icon,
            color: color
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encodeIfPresent(userId, forKey: .userId)
        try container.encode(name, forKey: .name)
        try container.encodeIfPresent(icon, forKey: .icon)
        try container.encodeIfPresent(color, forKey: .color)
    }
}

