import Foundation

struct ChatThreadsResponse: Decodable {
    let threads: [ChatThreadRow]
}

struct ChatThreadRow: Identifiable, Decodable, Hashable {
    let id: String
    let kind: String
    let title: String
    let memberCount: Int
    let createdAt: Date
    /// Последнее сообщение в треде (если бэкенд отдаёт в `GET …/threads`).
    let lastMessageBody: String?
    let lastMessageKind: String?
    let lastMessageAt: Date?
    let lastMessageFromUser: Bool
    let unreadCount: Int

    enum CodingKeys: String, CodingKey {
        case id, kind, title
        case memberCount = "member_count"
        case createdAt = "created_at"
        case lastMessageBody = "last_message_body"
        case lastMessageKind = "last_message_kind"
        case lastMessageAt = "last_message_at"
        case lastMessageFromUser = "last_message_from_user"
        case unreadCount = "unread_count"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        kind = try c.decode(String.self, forKey: .kind)
        title = try c.decode(String.self, forKey: .title)
        memberCount = try c.decodeIfPresent(Int.self, forKey: .memberCount) ?? 0
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        lastMessageBody = try c.decodeIfPresent(String.self, forKey: .lastMessageBody)
        lastMessageKind = try c.decodeIfPresent(String.self, forKey: .lastMessageKind)
        lastMessageAt = try c.decodeIfPresent(Date.self, forKey: .lastMessageAt)
        lastMessageFromUser = try c.decodeIfPresent(Bool.self, forKey: .lastMessageFromUser) ?? false
        unreadCount = try c.decodeIfPresent(Int.self, forKey: .unreadCount) ?? 0
    }
}

struct ChatMessagesResponse: Decodable {
    let messages: [ChatMessageRow]
}

struct ChatMessageRow: Identifiable, Decodable, Hashable {
    let id: Int64
    let threadId: String
    let clientId: String
    let senderClientId: String?
    let direction: String
    let kind: String
    let body: String
    let seen: Bool
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, direction, kind, body, seen
        case threadId = "thread_id"
        case clientId = "client_id"
        case senderClientId = "sender_client_id"
        case createdAt = "created_at"
    }

    func isFromUser(me: String) -> Bool {
        if direction == "user" {
            if let s = senderClientId { return s == me }
            return clientId == me
        }
        return false
    }
}

struct PostChatMessageBody: Encodable {
    let threadId: String?
    let body: String
    let kind: String
}

struct PostChatMessageResponse: Decodable {
    let ok: Bool?
    let message: ChatMessageRow?
}

struct MeResponse: Decodable {
    struct Settings: Decodable {
        let displayName: String?
        let hideFromDirectory: Bool?

        enum CodingKeys: String, CodingKey {
            case displayName = "display_name"
            case hideFromDirectory = "hide_from_directory"
        }
    }

    let clientId: String
    let settings: Settings?

    enum CodingKeys: String, CodingKey {
        case clientId = "client_id"
        case settings
    }

    var displayName: String {
        (settings?.displayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

struct PatchProfileBody: Encodable {
    let displayName: String?
    let hideFromDirectory: Bool?

    enum CodingKeys: String, CodingKey {
        case displayName = "display_name"
        case hideFromDirectory = "hide_from_directory"
    }
}
