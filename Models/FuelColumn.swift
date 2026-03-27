import Foundation

/// Колонка на АЗС (демо: занятость как в референсе Tatneft).
struct FuelColumn: Identifiable, Hashable {
    let id: Int
    var fuelsSummary: String
    var isOccupied: Bool

    var title: String { "Колонка \(id)" }

    static let demoSet: [FuelColumn] = [
        FuelColumn(id: 1, fuelsSummary: "АИ-95, ДТ", isOccupied: false),
        FuelColumn(id: 2, fuelsSummary: "АИ-95, ДТ", isOccupied: true),
        FuelColumn(id: 3, fuelsSummary: "АИ-95, ДТ", isOccupied: false),
        FuelColumn(id: 4, fuelsSummary: "АИ-95, ДТ", isOccupied: true),
    ]
}
