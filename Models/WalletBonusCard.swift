import Foundation

struct BindCardPANBody: Encodable {
    let pan: String
}

struct CardFingerprintResponse: Decodable {
    let clientIdHash: String
    let hashAlgorithm: String
    let externalClientId: String
    let last4: String

    enum CodingKeys: String, CodingKey {
        case clientIdHash = "client_id_hash"
        case hashAlgorithm = "hash_algorithm"
        case externalClientId = "external_client_id"
        case last4
    }
}
