import Foundation

/// Элемент `GET /api/v1/map/bbox` (публичный, без Bearer).
struct MapPOI: Identifiable, Decodable, Hashable {
    let id: Int64
    let kind: String
    let title: String
    let subtitle: String?
    let lat: Double
    let lng: Double
    let azsNumber: Int?
    let address: String?
    let logoURL: String?

    enum CodingKeys: String, CodingKey {
        case id, kind, title, subtitle, lat, lng, address
        case azsNumber = "azs_number"
        case logoURL = "logo_url"
    }
}

struct MapBBoxResponse: Decodable {
    let items: [MapPOI]
    let count: Int
}
