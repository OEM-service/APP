import Foundation

/// Ответ `GET /api/v1/mobile/me/bon-wallet` — реальный bech32-адрес BON для `external_id` = client_id.
struct BonWalletInfo: Decodable, Sendable {
    let address: String
    let externalId: String
    let chainId: String
    let lcdUrl: String?
    let mode: String?

    enum CodingKeys: String, CodingKey {
        case address
        case externalId = "external_id"
        case chainId = "chain_id"
        case lcdUrl = "lcd_url"
        case mode
    }
}
