import Foundation

enum AssistantClientError: LocalizedError {
    case invalidURL
    case httpStatus(Int, String?)
    case decoding
    case emptyReply

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Неверный адрес сервера в настройках."
        case let .httpStatus(code, body):
            if code == 401 {
                return "Нужен корректный Bearer-токен (секрет сервера) в настройках."
            }
            return "Ошибка сервера (\(code)): \(body ?? "")"
        case .decoding:
            return "Не удалось разобрать ответ сервера."
        case .emptyReply:
            return "Пустой ответ."
        }
    }
}

struct AssistantChatResponse: Decodable {
    let conversation_id: String
    let reply: String
    let user_message_id: String
    let assistant_message_id: String
}

private struct ChatRequestBody: Encodable {
    let external_id: String
    let conversation_id: String?
    let message: String
    let metadata: [String: String]
}

enum AssistantClient {
    static func sendChat(message: String) async throws -> AssistantChatResponse {
        let base = AssistantSettings.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: base + "/v1/chat") else {
            throw AssistantClientError.invalidURL
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let token = AssistantSettings.bearerToken.trimmingCharacters(in: .whitespacesAndNewlines)
        if !token.isEmpty {
            let bearer = token.lowercased().hasPrefix("bearer ") ? token : "Bearer \(token)"
            req.setValue(bearer, forHTTPHeaderField: "Authorization")
        }

        let body = ChatRequestBody(
            external_id: AssistantSettings.externalId,
            conversation_id: AssistantSettings.conversationId,
            message: message,
            metadata: [
                "channel": "ios",
                "app": "MarketBonus",
            ]
        )
        req.httpBody = try JSONEncoder().encode(body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else {
            throw AssistantClientError.httpStatus(-1, nil)
        }
        guard (200 ... 299).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8)
            throw AssistantClientError.httpStatus(http.statusCode, text)
        }

        let decoded = try JSONDecoder().decode(AssistantChatResponse.self, from: data)
        AssistantSettings.conversationId = decoded.conversation_id
        return decoded
    }

    private struct RegisterBody: Encodable {
        let device_id: String
        let platform: String
    }

    private struct RegisterResponse: Decodable {
        let client_id: String
        let token: String
    }

    /// Регистрация mobile-клиента на `/api/v1/mobile/register`.
    @MainActor
    static func register() async throws {
        let base = AssistantSettings.backendBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: base + "/api/v1/mobile/register") else {
            throw AssistantClientError.invalidURL
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body = RegisterBody(device_id: AssistantSettings.mobileDeviceId, platform: "ios")
        req.httpBody = try JSONEncoder().encode(body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else {
            throw AssistantClientError.httpStatus(-1, nil)
        }
        guard (200 ... 299).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8)
            throw AssistantClientError.httpStatus(http.statusCode, text)
        }

        let decoded: RegisterResponse
        do {
            decoded = try JSONDecoder().decode(RegisterResponse.self, from: data)
        } catch {
            throw AssistantClientError.decoding
        }

        AssistantSettings.registeredClientId = decoded.client_id
        AssistantSettings.mobileAccessToken = decoded.token
    }

    /// Гарантирует, что mobile-клиент зарегистрирован (token + client_id).
    static func ensureRegistered() async throws {
        let token = AssistantSettings.mobileAccessToken.trimmingCharacters(in: .whitespacesAndNewlines)
        let id = AssistantSettings.registeredClientId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard token.isEmpty || id.isEmpty else { return }
        try await register()
    }
}
