import Foundation

/// Стартовый URL для первого запроса `GET /api/v1/public/app-config`.
/// В Release задайте `INFOPLIST_KEY_APIBaseURL` на прод-домен (без слэша в конце).
enum AppBackendConfig {
    static var bundledBootstrapBaseURL: String {
        if let s = Bundle.main.object(forInfoDictionaryKey: "APIBaseURL") as? String {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { return normalizeBaseURL(t) }
        }
        return "http://127.0.0.1:8080"
    }

    static func normalizeBaseURL(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }
}
