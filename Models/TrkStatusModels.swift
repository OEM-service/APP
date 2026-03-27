import Foundation

struct TrkStatusResponse: Decodable, Equatable {
    let fuellingPoints: [TrkFuellingPointDTO]

    enum CodingKeys: String, CodingKey {
        case fuellingPoints = "fuelling_points"
    }
}

struct TrkFuellingPointDTO: Decodable, Equatable, Identifiable {
    let fuellingPointId: Int
    let status: Int
    let item: String?
    let fuelName: String?
    let price: Double?
    let availableLiters: Double?

    var id: Int { fuellingPointId }

    enum CodingKeys: String, CodingKey {
        case fuellingPointId = "fuelling_point_id"
        case status
        case item
        case fuelName = "fuel_name"
        case price
        case availableLiters = "available_liters"
    }
}

