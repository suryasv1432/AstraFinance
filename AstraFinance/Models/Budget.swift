import Foundation
import SwiftData

@Model
final class Budget: Identifiable, Codable {
    @Attribute(.unique) var id: UUID
    var userId: UUID
    var categoryId: UUID?
    var amount: Int
    var startDate: Date
    var endDate: Date
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case categoryId = "category_id"
        case amount
        case startDate = "start_date"
        case endDate = "end_date"
        case createdAt = "created_at"
    }

    init(
        id: UUID = UUID(),
        userId: UUID,
        categoryId: UUID? = nil,
        amount: Int,
        startDate: Date,
        endDate: Date,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.categoryId = categoryId
        self.amount = amount
        self.startDate = startDate
        self.endDate = endDate
        self.createdAt = createdAt
    }

    required convenience init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        let userId = try container.decode(UUID.self, forKey: .userId)
        let categoryId = try container.decodeIfPresent(UUID.self, forKey: .categoryId)
        let amount = try container.decode(Int.self, forKey: .amount)
        let startDate = try container.decode(Date.self, forKey: .startDate)
        let endDate = try container.decode(Date.self, forKey: .endDate)
        let createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()

        self.init(
            id: id,
            userId: userId,
            categoryId: categoryId,
            amount: amount,
            startDate: startDate,
            endDate: endDate,
            createdAt: createdAt
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(userId, forKey: .userId)
        try container.encodeIfPresent(categoryId, forKey: .categoryId)
        try container.encode(amount, forKey: .amount)
        try container.encode(startDate, forKey: .startDate)
        try container.encode(endDate, forKey: .endDate)
        try container.encode(createdAt, forKey: .createdAt)
    }
}

