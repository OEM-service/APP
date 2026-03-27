import Foundation

enum MobileCallsAPI {
    static func invite(calleeId: String, video: Bool) async throws -> CallInviteResponse {
        let b = CallInviteBody(calleeClientId: calleeId, video: video)
        let data = try MobileJSON.encoder.encode(b)
        return try await MobileHTTP.post("/api/v1/mobile/comms/call-invite", body: data, as: CallInviteResponse.self)
    }

    static func setStatus(callId: String, status: String) async throws {
        let b = CallStatusBody(callId: callId, status: status)
        let data = try MobileJSON.encoder.encode(b)
        try await MobileHTTP.postVoid("/api/v1/mobile/comms/call-status", body: data)
    }

    static func recent(limit: Int = 30) async throws -> [CallRow] {
        let r: CallsRecentResponse = try await MobileHTTP.get(
            "/api/v1/mobile/comms/calls/recent?limit=\(limit)",
            as: CallsRecentResponse.self
        )
        return r.calls
    }

    static func livekitToken(room: String) async throws -> LiveKitTokenResponse {
        let b = LiveKitTokenBody(room: room)
        let data = try MobileJSON.encoder.encode(b)
        return try await MobileHTTP.post("/api/v1/mobile/comms/livekit/token", body: data, as: LiveKitTokenResponse.self)
    }
}
