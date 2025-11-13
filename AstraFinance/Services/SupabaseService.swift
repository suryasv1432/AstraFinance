import Foundation
import Supabase

enum AppError: LocalizedError, Equatable {
    case missingEnvironmentKey(String)
    case invalidConfiguration(String)
    case network(String)
    case decoding(String)
    case encoding(String)
    case api(String)
    case unauthorized
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .missingEnvironmentKey(let key):
            return "Missing environment value for \(key). Please update your configuration."
        case .invalidConfiguration(let reason):
            return "Configuration error: \(reason)"
        case .network(let message):
            return "Network error: \(message)"
        case .decoding(let message):
            return "Decoding error: \(message)"
        case .encoding(let message):
            return "Encoding error: \(message)"
        case .api(let message):
            return "API error: \(message)"
        case .unauthorized:
            return "Your session has expired. Please log in again."
        case .unknown(let message):
            return message
        }
    }
}

enum EnvironmentReader {
    static func value(for key: String) -> String? {
        if let environmentValue = ProcessInfo.processInfo.environment[key], !environmentValue.isEmpty {
            return environmentValue
        }

        if let plistValue = Bundle.main.object(forInfoDictionaryKey: key) as? String, !plistValue.isEmpty {
            return plistValue
        }

        if let url = Bundle.main.url(forResource: "Config", withExtension: "plist"),
           let data = try? Data(contentsOf: url),
           let dictionary = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
           let rawValue = dictionary[key] as? String,
           !rawValue.isEmpty {
            return rawValue
        }

        return nil
    }
}

extension JSONDecoder {
    static let supabase: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()
}

extension JSONEncoder {
    static let supabase: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.keyEncodingStrategy = .convertToSnakeCase
        return encoder
    }()
}

final class SupabaseService {
    static let shared = SupabaseService()

    let client: SupabaseClient

    private init() {
#if DEBUG
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            let placeholderURL = URL(string: "https://example.supabase.co")!
            client = SupabaseClient(supabaseURL: placeholderURL, supabaseKey: "anon-key")
            return
        }
#endif
        guard let urlString = EnvironmentReader.value(for: "SUPABASE_URL"),
              let url = URL(string: urlString),
              let anonKey = EnvironmentReader.value(for: "SUPABASE_ANON_KEY") else {
            fatalError("Supabase credentials are missing. Ensure SUPABASE_URL and SUPABASE_ANON_KEY are set.")
        }

        var configuration = SupabaseClient.Configuration()
        configuration.auth.storage = .init(storage: InMemoryAuthStorage())
        configuration.realtime.protocol = .websocket
        configuration.database.schema = "public"

        client = SupabaseClient(
            supabaseURL: url,
            supabaseKey: anonKey,
            configuration: configuration
        )
    }

    func handle(_ error: Error) -> AppError {
        if let appError = error as? AppError {
            return appError
        }

        if let supabaseError = error as? SupabaseError {
            switch supabaseError {
            case .api(let response, let data):
                let message = response.message ?? (data.flatMap { String(data: $0, encoding: .utf8) } ?? "Unknown API error")
                if response.statusCode == 401 {
                    return .unauthorized
                }
                return .api(message)
            case .decodingError(let decodingError):
                return .decoding(decodingError.localizedDescription)
            case .encodingError(let encodingError):
                return .encoding(encodingError.localizedDescription)
            case .postgrestError(let postgrestError):
                return .api(postgrestError.message)
            case .otherError(let other):
                return .unknown(other.localizedDescription)
            }
        }

        if let urlError = error as? URLError {
            return .network(urlError.localizedDescription)
        }

        return .unknown(error.localizedDescription)
    }
}

