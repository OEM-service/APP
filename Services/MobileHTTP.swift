import Foundation

enum MobileHTTPError: LocalizedError {
    case invalidURL
    case notRegistered
    case status(Int, String?)
    case decoding(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Неверный URL."
        case .notRegistered:
            return "Сначала подключитесь к серверу (регистрация)."
        case let .status(code, body):
            return "Ошибка \(code): \(formatStatusBody(body))"
        case .decoding:
            return "Не удалось разобрать ответ сервера."
        }
    }

    private func formatStatusBody(_ body: String?) -> String {
        guard let body, !body.isEmpty else { return "" }
        guard let data = body.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return String(body.prefix(200))
        }

        var parts: [String] = []
        if let error = obj["error"] as? String, !error.isEmpty {
            parts.append(error)
        }
        if let flowStep = stringValue(obj["flow_step"]) ?? stringValue(obj["flowStep"]) {
            parts.append("flowStep=\(flowStep)")
        }
        if let servioCode = obj["servio_error_code"] {
            parts.append("SERVIO=\(intValue(servioCode) ?? -1)")
        }
        if let servioDesc = obj["servio_error_desc"] as? String, !servioDesc.isEmpty {
            parts.append(servioDesc)
        }

        if parts.isEmpty {
            return String(body.prefix(200))
        }
        return parts.joined(separator: " | ")
    }

    private func intValue(_ raw: Any) -> Int? {
        if let i = raw as? Int { return i }
        if let d = raw as? Double { return Int(d) }
        if let s = raw as? String { return Int(s) }
        return nil
    }

    private func stringValue(_ raw: Any?) -> String? {
        guard let raw else { return nil }
        if let s = raw as? String, !s.isEmpty { return s }
        return nil
    }
}

enum MobileJSON {
    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        let fmt = ISO8601DateFormatter()
        fmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        d.dateDecodingStrategy = .custom { dec in
            let c = try dec.singleValueContainer()
            let s = try c.decode(String.self)
            if let date = fmt.date(from: s) { return date }
            fmt.formatOptions = [.withInternetDateTime]
            if let date = fmt.date(from: s) { return date }
            throw DecodingError.dataCorruptedError(in: c, debugDescription: "Bad date: \(s)")
        }
        return d
    }()

    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        return e
    }()
}

enum MobileHTTP {
    private static func baseURL() throws -> String {
        let b = AssistantSettings.backendBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !b.isEmpty, URL(string: b) != nil else { throw MobileHTTPError.invalidURL }
        return b
    }

    private static func bearer() throws -> String {
        let t = AssistantSettings.mobileAccessToken.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { throw MobileHTTPError.notRegistered }
        return t
    }

    static func request(path: String, method: String, body: Data? = nil) async throws -> (Data, HTTPURLResponse) {
        let base = try baseURL()
        let pathNorm = path.hasPrefix("/") ? path : "/" + path
        guard let url = URL(string: base + pathNorm) else {
            throw MobileHTTPError.invalidURL
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let token = try bearer()
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = body
        }
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else {
            throw MobileHTTPError.status(-1, nil)
        }
        return (data, http)
    }

    static func get<T: Decodable>(_ path: String, as _: T.Type) async throws -> T {
        let (data, http) = try await request(path: path, method: "GET")
        guard (200 ... 299).contains(http.statusCode) else {
            throw MobileHTTPError.status(http.statusCode, String(data: data, encoding: .utf8))
        }
        do {
            return try MobileJSON.decoder.decode(T.self, from: data)
        } catch {
            throw MobileHTTPError.decoding(error)
        }
    }

    static func post<T: Decodable>(_ path: String, body: Data, as _: T.Type) async throws -> T {
        let (data, http) = try await request(path: path, method: "POST", body: body)
        guard (200 ... 299).contains(http.statusCode) else {
            throw MobileHTTPError.status(http.statusCode, String(data: data, encoding: .utf8))
        }
        do {
            return try MobileJSON.decoder.decode(T.self, from: data)
        } catch {
            throw MobileHTTPError.decoding(error)
        }
    }

    static func postVoid(_ path: String, body: Data) async throws {
        let (data, http) = try await request(path: path, method: "POST", body: body)
        guard (200 ... 299).contains(http.statusCode) else {
            throw MobileHTTPError.status(http.statusCode, String(data: data, encoding: .utf8))
        }
    }

    static func patchVoid(_ path: String, body: Data) async throws {
        let (data, http) = try await request(path: path, method: "PATCH", body: body)
        guard (200 ... 299).contains(http.statusCode) else {
            throw MobileHTTPError.status(http.statusCode, String(data: data, encoding: .utf8))
        }
    }
}
