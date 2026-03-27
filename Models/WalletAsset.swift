import Foundation

/// Строка саббонуса внутри общего баланса (демо до API кошелька).
struct WalletBonusSubline: Identifiable, Hashable {
    let id: String
    let title: String
    let amountDisplay: String
}

/// Актив в списке кошелька (бонусные программы, валюты и т.п.).
struct WalletAsset: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String?
    let balanceDisplay: String
    let symbolName: String
}

/// Демо-данные; позже заменить ответом API.
enum WalletDemoData {
    static let totalBalanceDisplay = "140,02"
    static let totalCurrencySuffix = "б"

    static let subBonuses: [WalletBonusSubline] = [
        WalletBonusSubline(id: "fuel", title: "Топливо · fuel_loyalty", amountDisplay: "100,02"),
        WalletBonusSubline(id: "partner", title: "Партнёрские начисления", amountDisplay: "40,00"),
    ]

    static let assets: [WalletAsset] = [
        WalletAsset(id: "fuel_main", title: "FUEL основной", subtitle: "Заправки и АЗС", balanceDisplay: "2 402 б", symbolName: "fuelpump.fill"),
        WalletAsset(id: "game", title: "Путь (игра)", subtitle: "Кубики и партнёры", balanceDisplay: "180 б", symbolName: "dice.fill"),
        WalletAsset(id: "shop", title: "Магазины у трассы", subtitle: "Магнолия и др.", balanceDisplay: "3 100 б", symbolName: "basket.fill"),
        WalletAsset(id: "promo", title: "Промо-бонусы", subtitle: "Акции месяца", balanceDisplay: "500 б", symbolName: "star.fill"),
        WalletAsset(id: "pending", title: "На подтверждении", subtitle: "Списания в обработке", balanceDisplay: "120 б", symbolName: "clock.fill"),
    ]
}
