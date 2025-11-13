import Foundation
import SwiftData

enum AIMessageRole: String, Codable {
    case system
    case user
    case assistant
}

@Model
final class AIMessage: Identifiable, Codable {
    @Attribute(.unique) var id: UUID
    var userId: UUID
    var role: AIMessageRole
    var content: String
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case role
        case content
        case createdAt = "created_at"
    }

    init(
        id: UUID = UUID(),
        userId: UUID,
        role: AIMessageRole,
        content: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.role = role
        self.content = content
        self.createdAt = createdAt
    }

    required convenience init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        let userId = try container.decode(UUID.self, forKey: .userId)
        let role = try container.decode(AIMessageRole.self, forKey: .role)
        let content = try container.decode(String.self, forKey: .content)
        let createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()

        self.init(
            id: id,
            userId: userId,
            role: role,
            content: content,
            createdAt: createdAt
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(userId, forKey: .userId)
        try container.encode(role, forKey: .role)
        try container.encode(content, forKey: .content)
        try container.encode(createdAt, forKey: .createdAt)
    }
}

