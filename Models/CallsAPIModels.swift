import Foundation

struct CallInviteBody: Encodable {
    let calleeClientId: String
    let video: Bool

    enum CodingKeys: String, CodingKey {
        case calleeClientId = "callee_client_id"
        case video
    }
}

struct CallInviteResponse: Decodable {
    let callId: String
    let room: String
    let video: Bool?
    let livekitUrl: String

    enum CodingKeys: String, CodingKey {
        case callId = "call_id"
        case room, video
        case livekitUrl = "livekit_url"
    }
}

struct CallStatusBody: Encodable {
    let callId: String
    let status: String

    enum CodingKeys: String, CodingKey {
        case callId = "call_id"
        case status
    }
}

struct CallsRecentResponse: Decodable {
    let calls: [CallRow]
}

struct CallRow: Identifiable, Decodable, Hashable {
    let id: String
    let roomName: String
    let initiatorClientId: String
    let calleeClientId: String
    let status: String
    let video: Bool?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, status, video
        case roomName = "room_name"
        case initiatorClientId = "initiator_client_id"
        case calleeClientId = "callee_client_id"
        case createdAt = "created_at"
    }
}

struct LiveKitTokenBody: Encodable {
    let room: String
}

struct LiveKitTokenResponse: Decodable {
    let token: String
    let room: String
    let livekitUrl: String

    enum CodingKeys: String, CodingKey {
        case token, room
        case livekitUrl = "livekit_url"
    }
}
