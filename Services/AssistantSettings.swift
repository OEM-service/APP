import Foundation

/// Настройки подключения к `client-assistant-api`.
/// OpenAI ключ храните только на сервере (`.env`), не в приложении.
enum AssistantSettings {
    private static let baseURLKey = "assistant_api_base_url"
    private static let backendBaseURLKey = "assistant_backend_base_url"
    private static let bearerKey = "assistant_api_bearer"
    private static let externalIdKey = "assistant_external_id"
    private static let conversationIdKey = "assistant_conversation_id"

    // Mobile registration (client ⇄ backend /api/v1/mobile/register)
    private static let registeredClientIdKey = "assistant_mobile_client_id"
    private static let deviceIdKey = "assistant_mobile_device_id"
    private static let mobileAccessTokenAccount = "assistant_mobile_access_token"

    private static let `defaults` = UserDefaults.standard

    /// Базовый URL без завершающего слэша, например `http://127.0.0.1:8093`
    static var baseURL: String {
        get {
            let v = `defaults`.string(forKey: baseURLKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return v.isEmpty ? "http://127.0.0.1:8093" : v
        }
        set { `defaults`.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: baseURLKey) }
    }

    /// Базовый URL бэкенда для mobile API (например `http://127.0.0.1:8080`).
    /// Без сохранённого значения используется встроенный bootstrap из `APIBaseURL` в Info.plist.
    static var backendBaseURL: String {
        get {
            if let v = `defaults`.string(forKey: backendBaseURLKey) {
                let t = v.trimmingCharacters(in: .whitespacesAndNewlines)
                if !t.isEmpty {
                    return AppBackendConfig.normalizeBaseURL(t)
                }
            }
            return AppBackendConfig.bundledBootstrapBaseURL
        }
        set {
            let t = AppBackendConfig.normalizeBaseURL(newValue)
            if t.isEmpty {
                `defaults`.removeObject(forKey: backendBaseURLKey)
            } else {
                `defaults`.set(t, forKey: backendBaseURLKey)
            }
        }
    }

    /// Есть ли явно сохранённый URL (не только встроенный из plist).
    static var hasPersistedBackendBaseURL: Bool {
        let v = `defaults`.string(forKey: backendBaseURLKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return !v.isEmpty
    }

    static func resetBackendBaseURLToBundled() {
        `defaults`.removeObject(forKey: backendBaseURLKey)
    }

    /// `ASSISTANT_SERVER_SECRET`, если включён на сервере (опционально).
    static var bearerToken: String {
        get { `defaults`.string(forKey: bearerKey) ?? "" }
        set { `defaults`.set(newValue, forKey: bearerKey) }
    }

    /// Стабильный device id для `/api/v1/mobile/register`.
    static var mobileDeviceId: String {
        get {
            if let existing = `defaults`.string(forKey: deviceIdKey), !existing.isEmpty {
                return existing
            }
            let id = UUID().uuidString
            `defaults`.set(id, forKey: deviceIdKey)
            return id
        }
        set { `defaults`.set(newValue, forKey: deviceIdKey) }
    }

    /// Токен из `/api/v1/mobile/register` (храним в Keychain).
    static var mobileAccessToken: String {
        get { KeychainStore.load(account: mobileAccessTokenAccount) ?? "" }
        set {
            if newValue.isEmpty {
                KeychainStore.delete(account: mobileAccessTokenAccount)
            } else {
                try? KeychainStore.save(newValue, account: mobileAccessTokenAccount)
            }
        }
    }

    /// `client_id` из `/api/v1/mobile/register` (не секрет, храним в UserDefaults).
    static var registeredClientId: String {
        get { `defaults`.string(forKey: registeredClientIdKey) ?? "" }
        set { `defaults`.set(newValue, forKey: registeredClientIdKey) }
    }

    /// Стабильный ID пользователя для API.
    static var externalId: String {
        get {
            if let existing = `defaults`.string(forKey: externalIdKey), !existing.isEmpty {
                return existing
            }
            let id = "ios-" + UUID().uuidString
            `defaults`.set(id, forKey: externalIdKey)
            return id
        }
        set { `defaults`.set(newValue, forKey: externalIdKey) }
    }

    static var conversationId: String? {
        get {
            let s = `defaults`.string(forKey: conversationIdKey) ?? ""
            return s.isEmpty ? nil : s
        }
        set {
            if let v = newValue, !v.isEmpty {
                `defaults`.set(v, forKey: conversationIdKey)
            } else {
                `defaults`.removeObject(forKey: conversationIdKey)
            }
        }
    }

    static func resetConversation() {
        `defaults`.removeObject(forKey: conversationIdKey)
    }

    /// Сбросить регистрацию mobile-клиента (token + client_id).
    static func clearMobileRegistration() {
        mobileAccessToken = ""
        registeredClientId = ""
    }
}
