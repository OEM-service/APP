import Foundation

enum FuelType: String, CaseIterable, Identifiable {
    case ai95 = "АИ-95"
    case ai98 = "АИ-98"
    case diesel = "ДТ"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .ai95: return "fuelpump.fill"
        case .ai98: return "flame.fill"
        case .diesel: return "leaf.fill"
        }
    }

    func pricePerLiter(at station: Station) -> Decimal {
        switch self {
        case .ai95: return station.priceAI95
        case .ai98: return station.priceAI98
        case .diesel: return station.priceDiesel
        }
    }

    /// Код позиции на стенде SERVIO (подстройте под конфигурацию АЗС).
    var standFuelItemCode: String {
        switch self {
        case .ai95: return "1"
        case .ai98: return "2"
        case .diesel: return "3"
        }
    }
}
