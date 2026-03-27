import Foundation

enum MoneyFormat {
    static func rub(_ value: Decimal) -> String {
        let n = NSDecimalNumber(decimal: value)
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 2
        f.locale = Locale(identifier: "ru_RU")
        let s = f.string(from: n) ?? "—"
        return "\(s) ₽"
    }
}
