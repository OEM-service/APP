import Foundation

enum MobileChatAPI {
    static func listThreads() async throws -> [ChatThreadRow] {
        let r: ChatThreadsResponse = try await MobileHTTP.get("/api/v1/mobile/chat/threads", as: ChatThreadsResponse.self)
        return r.threads
    }

    static func listMessages(threadId: String, afterId: Int64 = 0, limit: Int = 80) async throws -> [ChatMessageRow] {
        let enc = threadId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? threadId
        let path =
            "/api/v1/mobile/chat/messages?thread_id=\(enc)&after_id=\(afterId)&limit=\(limit)"
        let r: ChatMessagesResponse = try await MobileHTTP.get(path, as: ChatMessagesResponse.self)
        return r.messages
    }

    static func sendText(threadId: String?, body: String) async throws -> ChatMessageRow? {
        let b = PostChatMessageBody(threadId: threadId, body: body, kind: "text")
        let data = try MobileJSON.encoder.encode(b)
        let (raw, http) = try await MobileHTTP.request(path: "/api/v1/mobile/chat/messages", method: "POST", body: data)
        guard (200 ... 299).contains(http.statusCode) else {
            throw MobileHTTPError.status(http.statusCode, String(data: raw, encoding: .utf8))
        }
        let decoded = try MobileJSON.decoder.decode(PostChatMessageResponse.self, from: raw)
        return decoded.message
    }
}
