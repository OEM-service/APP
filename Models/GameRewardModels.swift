import Foundation

enum GameMintBrand: String {
    case gazpromneft
    case magnolia
}

struct GameCreditResponse: Decodable {
    let ok: Bool
    let credited: Int
    let gamePartnerGazpromneftPoints: Int
    let gamePartnerMagnoliaPoints: Int

    enum CodingKeys: String, CodingKey {
        case ok
        case credited
        case gamePartnerGazpromneftPoints = "game_partner_gazpromneft_points"
        case gamePartnerMagnoliaPoints = "game_partner_magnolia_points"
    }
}
