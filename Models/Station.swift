import Foundation

struct Station: Identifiable, Hashable {
    let id: String
    let name: String
    let address: String
    let distanceKm: Double
    /// Цена за литр, ₽
    let priceAI95: Decimal
    let priceAI98: Decimal
    let priceDiesel: Decimal
    let isOpen24h: Bool
    /// Номер АЗС для mobile API / SERVIO (с карты или вручную).
    let azsNumber: Int?
    /// id точки на карте (`map_pois`), если станция с bbox.
    let mapPOIId: Int64?

    static let mock: [Station] = [
        Station(
            id: "mock-1",
            name: "АЗС «Северная»",
            address: "Ленинский проспект, 142",
            distanceKm: 1.2,
            priceAI95: 62.90,
            priceAI98: 71.50,
            priceDiesel: 68.40,
            isOpen24h: true,
            azsNumber: nil,
            mapPOIId: nil
        ),
        Station(
            id: "mock-2",
            name: "АЗС «Кольцевая»",
            address: "МКАД, 33-й км",
            distanceKm: 3.8,
            priceAI95: 61.40,
            priceAI98: 70.20,
            priceDiesel: 67.10,
            isOpen24h: true,
            azsNumber: nil,
            mapPOIId: nil
        ),
        Station(
            id: "mock-3",
            name: "АЗС «Южная»",
            address: "Варшавское ш., 88",
            distanceKm: 5.1,
            priceAI95: 63.10,
            priceAI98: 72.00,
            priceDiesel: 68.90,
            isOpen24h: false,
            azsNumber: nil,
            mapPOIId: nil
        ),
    ]

    /// Конвертация элемента карты (`MapPOI`) в `Station`.
    /// Публичный bbox API не возвращает цены, поэтому для компоновки интерфейса ставим демо-цены.
    static func fromMapPOI(_ p: MapPOI, distanceKm: Double) -> Station {
        Station(
            id: "poi-\(p.id)",
            name: p.title,
            address: p.address ?? "",
            distanceKm: distanceKm,
            priceAI95: 0,
            priceAI98: 0,
            priceDiesel: 0,
            isOpen24h: true,
            azsNumber: p.azsNumber,
            mapPOIId: p.id
        )
    }
}
