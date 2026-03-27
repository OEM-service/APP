import Foundation

enum MobileProfileAPI {
    static func me() async throws -> MeResponse {
        try await MobileHTTP.get("/api/v1/mobile/me", as: MeResponse.self)
    }

    static func patchProfile(displayName: String?, hideFromDirectory: Bool?) async throws {
        let b = PatchProfileBody(displayName: displayName, hideFromDirectory: hideFromDirectory)
        let data = try MobileJSON.encoder.encode(b)
        try await MobileHTTP.patchVoid("/api/v1/mobile/me/profile", body: data)
    }
}
