import Foundation

enum MobileGameRewardAPI {
    /// Начисление игровых баллов партнёра на сервере (`settings` клиента). По умолчанию 200.
    static func creditPartner(partner: String, amount: Int = 200) async throws -> GameCreditResponse {
        struct Body: Encodable {
            let partner: String
            let amount: Int
        }
        let data = try MobileJSON.encoder.encode(Body(partner: partner, amount: amount))
        return try await MobileHTTP.post("/api/v1/mobile/game/credit-partner", body: data, as: GameCreditResponse.self)
    }
}
