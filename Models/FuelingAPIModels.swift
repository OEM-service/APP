import Foundation

/// Тело `POST /api/v1/mobile/fueling/sessions` (camelCase как в Go `CreateSessionRequest`).
struct MobileFuelingCreateSessionBody: Encodable {
    let azsNumber: Int
    let fuellingPointId: Int
    let fuelItem: String
    let fuelName: String
    let presetMode: Int
    let presetQuantity: Double
    let presetAmount: Double
}

struct FuelingSessionCreateResponse: Decodable {
    let sessionId: String
    let status: String?
    let message: String?
}

/// Один шаг цепочки (`trace_events` / `fuelingProtocol.events`).
struct FuelingTraceEvent: Codable, Equatable {
    let ts: String?
    let step: String?
    let outcome: String?
    let detail: String?
    let err: String?
    let servioCode: Int?
}

/// Итог заправки: `succeeded` | `failed` | `partial` | `in_progress` и пояснение.
struct FuelingProtocolSummary: Codable, Equatable {
    let verdict: String?
    let verdictDetail: String?
    let failedStep: String?
    let lastError: String?
    let events: [FuelingTraceEvent]?
}

/// Ответ `SessionDTO` с бэкенда (поля опциональны для устойчивости к частичным ответам).
struct FuelingSessionDTO: Codable, Equatable {
    let sessionId: String
    let azsNumber: Int?
    let fuellingPointId: Int?
    let fuelItem: String?
    let fuelName: String?
    let presetMode: Int?
    let presetQuantity: Double?
    let presetAmount: Double?
    let status: String?
    let flowStep: String?
    let servioTransId: Int?
    let columnPrice: Double?
    let servioLastOpId: Int?
    let actualQuantity: Double?
    let actualAmount: Double?
    let message: String?
    let fuelingProtocol: FuelingProtocolSummary?
}

struct MobileFuelingCorrectionBody: Encodable {
    let actualQuantity: Double
    let actualAmount: Double
}
