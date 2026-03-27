import Foundation

/// Заправка через mobile Bearer (`/api/v1/mobile/fueling/...`).
enum MobileFuelingAPI {
    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        return e
    }()

    private static let emptyBody = Data("{}".utf8)

    static func createSession(_ body: MobileFuelingCreateSessionBody) async throws -> FuelingSessionCreateResponse {
        let data = try encoder.encode(body)
        return try await MobileHTTP.post("/api/v1/mobile/fueling/sessions", body: data, as: FuelingSessionCreateResponse.self)
    }

    static func getSession(sessionId: String) async throws -> FuelingSessionDTO {
        try await MobileHTTP.get("/api/v1/mobile/fueling/sessions/\(sessionId)", as: FuelingSessionDTO.self)
    }

    static func flowRunPrepay(sessionId: String) async throws -> FuelingSessionDTO {
        try await MobileHTTP.post("/api/v1/mobile/fueling/sessions/\(sessionId)/flow/run-prepay", body: emptyBody, as: FuelingSessionDTO.self)
    }

    static func flowEnd(sessionId: String) async throws -> FuelingSessionDTO {
        try await MobileHTTP.post("/api/v1/mobile/fueling/sessions/\(sessionId)/flow/end", body: emptyBody, as: FuelingSessionDTO.self)
    }

    /// Опрос ТРК после налива: бэкенд заполняет `actualQuantity` / `actualAmount`, если стенд отдаёт факт в ответе.
    static func flowSyncActual(sessionId: String) async throws -> FuelingSessionDTO {
        try await MobileHTTP.post("/api/v1/mobile/fueling/sessions/\(sessionId)/flow/sync-actual", body: emptyBody, as: FuelingSessionDTO.self)
    }

    static func flowCorrection(sessionId: String, actualQuantity: Double, actualAmount: Double) async throws -> FuelingSessionDTO {
        let b = MobileFuelingCorrectionBody(actualQuantity: actualQuantity, actualAmount: actualAmount)
        let data = try encoder.encode(b)
        return try await MobileHTTP.post("/api/v1/mobile/fueling/sessions/\(sessionId)/flow/correction", body: data, as: FuelingSessionDTO.self)
    }

    /// Нормализованный опрос ТРК под iOS: статус/товар/цена/остаток по колонкам.
    static func getTrkStatus(azsNumber: Int, from: Int = 1, to: Int = 18) async throws -> TrkStatusResponse {
        var items: [URLQueryItem] = [
            URLQueryItem(name: "azsNumber", value: String(azsNumber)),
            URLQueryItem(name: "from", value: String(from)),
            URLQueryItem(name: "to", value: String(to))
        ]
        // URLComponents нужен только для корректного query-подключения.
        var c = URLComponents()
        c.queryItems = items
        let q = c.percentEncodedQuery ?? ""
        return try await MobileHTTP.get("/api/v1/mobile/fueling/trk/status?\(q)", as: TrkStatusResponse.self)
    }
}
