import Foundation

enum MobileWalletAPI {
    /// Привязка карты: сервер считает SHA1 от нормализованного PAN и сохраняет как идентификатор для precheck (`hash_algorithm: sha1`).
    static func bindCardFingerprint(pan: String) async throws -> CardFingerprintResponse {
        let body = try MobileJSON.encoder.encode(BindCardPANBody(pan: pan))
        return try await MobileHTTP.post("/api/v1/mobile/cards/fingerprint", body: body, as: CardFingerprintResponse.self)
    }
}
