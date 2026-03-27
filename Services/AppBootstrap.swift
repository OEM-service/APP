import Foundation

/// Подтягивает канонический `api_base_url` с бэка и сохраняет в `AssistantSettings`.
enum AppBootstrap {
    private struct PublicAppConfigBody: Decodable {
        let apiBaseURL: String?
        enum CodingKeys: String, CodingKey {
            case apiBaseURL = "api_base_url"
        }
    }

    /// `GET {seed}/api/v1/public/app-config` → нормализованный `api_base_url` или `seed`.
    static func resolveBackendBaseURL(seed: String) async throws -> String {
        let base = AppBackendConfig.normalizeBaseURL(seed)
        guard let url = URL(string: base + "/api/v1/public/app-config") else {
            throw URLError(.badURL)
        }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.timeoutInterval = 25
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let body = try JSONDecoder().decode(PublicAppConfigBody.self, from: data)
        guard let resolved = body.apiBaseURL?.trimmingCharacters(in: .whitespacesAndNewlines), !resolved.isEmpty else {
            return base
        }
        return AppBackendConfig.normalizeBaseURL(resolved)
    }

    static func resolveAndPersistBackendURL() async throws {
        let seed = AssistantSettings.backendBaseURL
        let resolved = try await resolveBackendBaseURL(seed: seed)
        AssistantSettings.backendBaseURL = resolved
    }
}
