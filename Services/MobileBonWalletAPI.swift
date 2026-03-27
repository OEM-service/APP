import Foundation

enum MobileBonWalletAPI {
    static func fetchMeBonWallet() async throws -> BonWalletInfo {
        try await MobileHTTP.get("/api/v1/mobile/me/bon-wallet", as: BonWalletInfo.self)
    }
}
