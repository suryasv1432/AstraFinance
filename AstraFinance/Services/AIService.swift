import Foundation
import Supabase

final class AIService {
    private struct OpenAIChatMessage: Codable {
        let role: String
        let content: String
    }

    private struct OpenAIChatRequest: Codable {
        let model: String
        let messages: [OpenAIChatMessage]
        let temperature: Double
    }

    private struct OpenAIChatResponse: Codable {
        struct Choice: Codable {
            let index: Int
            let message: OpenAIChatMessage
        }

        let choices: [Choice]
    }

    private let supabase: SupabaseService
    var supabaseService: SupabaseService { supabase }
    private let session: URLSession
    private let decoder = JSONDecoder.supabase
    private let encoder = JSONEncoder.supabase
    private let apiKey: String
    private let model: String

    init(
        supabaseService: SupabaseService = .shared,
        session: URLSession = .shared,
        model: String = "gpt-4o-mini"
    ) {
        self.supabase = supabaseService
        self.session = session
        self.model = model

        guard let key = EnvironmentReader.value(for: "OPENAI_API_KEY"), !key.isEmpty else {
            fatalError("Missing OPENAI_API_KEY in environment or Info.plist.")
        }

        self.apiKey = key
    }

    // MARK: - Supabase Storage

    func fetchMessages(for userId: UUID, limit: Int = 50) async throws -> [AIMessage] {
        do {
            return try await supabase.client.database
                .from("ai_messages")
                .select()
                .eq("user_id", value: userId.uuidString)
                .order("created_at", ascending: true)
                .limit(limit)
                .execute()
                .value
        } catch {
            throw supabase.handle(error)
        }
    }

    func persistMessage(_ message: AIMessage) async throws -> AIMessage {
        do {
            return try await supabase.client.database
                .from("ai_messages")
                .insert(message)
                .select()
                .single()
                .execute()
                .value
        } catch {
            throw supabase.handle(error)
        }
    }

    func clearMessages(for userId: UUID) async throws {
        do {
            _ = try await supabase.client.database
                .from("ai_messages")
                .delete()
                .eq("user_id", value: userId.uuidString)
                .execute()
        } catch {
            throw supabase.handle(error)
        }
    }

    // MARK: - AI Generation

    func generateInsights(
        prompt: String,
        history: [AIMessage],
        userId: UUID
    ) async throws -> AIMessage {
        // Check feature gate before processing
        await MainActor.run {
            FeatureGate.shared.resetMonthlyCounters()
        }
        
        let canSend = await MainActor.run {
            FeatureGate.shared.canSendAIMessage()
        }
        
        guard canSend else {
            // Return a paywall prompt message instead of throwing
            let paywallMessage = AIMessage(
                userId: userId,
                role: .assistant,
                content: """
You've reached your monthly limit of 10 AI messages on the free plan. 

Upgrade to Premium to get:
• Unlimited AI insights
• Unlimited budgets
• Export reports
• Premium themes
• Cloud backup & sync

Tap "Upgrade" to continue with unlimited access!
"""
            )
            return try await persistMessage(paywallMessage)
        }
        
        // Increment counter for free users
        await MainActor.run {
            FeatureGate.shared.incrementAICounter()
        }

        let conversation = history + [
            AIMessage(
                userId: userId,
                role: .user,
                content: prompt
            )
        ]

        let requestMessages = buildChatMessages(from: conversation)
        let response = try await sendChatRequest(messages: requestMessages)

        guard let choice = response.choices.first else {
            throw AppError.api("OpenAI response did not include any choices.")
        }

        let aiMessage = AIMessage(
            userId: userId,
            role: .assistant,
            content: choice.message.content.trimmingCharacters(in: .whitespacesAndNewlines)
        )

        return try await persistMessage(aiMessage)
    }

    func sendChatMessage(
        _ content: String,
        userId: UUID
    ) async throws -> AIMessage {
        let userMessage = AIMessage(
            userId: userId,
            role: .user,
            content: content
        )
        return try await persistMessage(userMessage)
    }

    // MARK: - Helpers

    private func buildChatMessages(from messages: [AIMessage]) -> [OpenAIChatMessage] {
        var chatMessages: [OpenAIChatMessage] = [
            OpenAIChatMessage(
                role: "system",
                content: """
You are Astra, an empathetic AI finance coach. Provide concise, actionable insights about spending, budgeting, and financial habits. Reference concrete numbers when available and suggest next steps.
"""
            )
        ]

        let sorted = messages.sorted { $0.createdAt < $1.createdAt }
        sorted.forEach { message in
            chatMessages.append(
                OpenAIChatMessage(
                    role: message.role.rawValue,
                    content: message.content
                )
            )
        }

        return chatMessages
    }

    private func sendChatRequest(messages: [OpenAIChatMessage]) async throws -> OpenAIChatResponse {
        var request = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let body = OpenAIChatRequest(
            model: model,
            messages: messages,
            temperature: 0.2
        )

        do {
            request.httpBody = try JSONEncoder().encode(body)
        } catch {
            throw AppError.encoding("Failed to encode OpenAI request: \(error.localizedDescription)")
        }

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.network("Invalid response from OpenAI.")
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            let message = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw AppError.api("OpenAI error (\(httpResponse.statusCode)): \(message)")
        }

        do {
            return try JSONDecoder().decode(OpenAIChatResponse.self, from: data)
        } catch {
            throw AppError.decoding("Failed to decode OpenAI response: \(error.localizedDescription)")
        }
    }
}

