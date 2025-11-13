import Foundation
import SwiftData

enum TransactionType: String, Codable, CaseIterable {
    case income
    case expense
}

@Model
final class Transaction: Identifiable, Codable {
    @Attribute(.unique) var id: UUID
    var userId: UUID
    var amount: Int
    var categoryId: UUID?
    var type: TransactionType
    var date: Date
    var note: String?
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case amount
        case categoryId = "category_id"
        case type
        case date
        case note
        case createdAt = "created_at"
    }

    init(
        id: UUID = UUID(),
        userId: UUID,
        amount: Int,
        categoryId: UUID? = nil,
        type: TransactionType,
        date: Date = Date(),
        note: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.amount = amount
        self.categoryId = categoryId
        self.type = type
        self.date = date
        self.note = note
        self.createdAt = createdAt
    }

    required convenience init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        let userId = try container.decode(UUID.self, forKey: .userId)
        let amount = try container.decode(Int.self, forKey: .amount)
        let categoryId = try container.decodeIfPresent(UUID.self, forKey: .categoryId)
        let type = try container.decode(TransactionType.self, forKey: .type)
        let date = try container.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        let note = try container.decodeIfPresent(String.self, forKey: .note)
        let createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()

        self.init(
            id: id,
            userId: userId,
            amount: amount,
            categoryId: categoryId,
            type: type,
            date: date,
            note: note,
            createdAt: createdAt
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(userId, forKey: .userId)
        try container.encode(amount, forKey: .amount)
        try container.encodeIfPresent(categoryId, forKey: .categoryId)
        try container.encode(type, forKey: .type)
        try container.encode(date, forKey: .date)
        try container.encodeIfPresent(note, forKey: .note)
        try container.encode(createdAt, forKey: .createdAt)
    }
}

