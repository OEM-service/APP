import SwiftUI

/// Баланс с разбивкой саббонусов и привязка карты для АЗС.
struct WalletBonusInfoView: View {
    @State private var bonusCardPAN = ""
    @State private var bonusCardBusy = false
    @State private var bonusCardStatus: String?
    @State private var bonusCardError: String?
    @State private var boundBonusLast4: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                balanceCard

                Text("Сумма по строкам — учебный пример; после подключения API подставятся реальные саббонусы программы.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)

                bonusCardSection
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Информация о бонусе")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var balanceCard: some View {
        VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.15, green: 0.2, blue: 0.45),
                            Color(red: 0.55, green: 0.12, blue: 0.18),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(minHeight: 168)
                .overlay {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Баланс")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white.opacity(0.85))
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(WalletDemoData.totalBalanceDisplay)
                                .font(.title.bold())
                                .foregroundStyle(.white)
                            Text(WalletDemoData.totalCurrencySuffix)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.9))
                        }
                        Divider()
                            .background(.white.opacity(0.35))
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(WalletDemoData.subBonuses) { line in
                                HStack {
                                    Text(line.title)
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.9))
                                    Spacer()
                                    Text(line.amountDisplay)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.white)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(20)
                }
                .shadow(color: Color.black.opacity(0.12), radius: 12, y: 4)
        }
    }

    private var bonusCardSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Карта для бонусов на АЗС")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)
            Text("Номер уходит на сервер по HTTPS; хранится только SHA1 и последние 4 цифры. На кассе тот же SHA1 должен совпадать с расчётом терминала.")
                .font(.caption)
                .foregroundStyle(AppTheme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
            SecureField("Номер карты", text: $bonusCardPAN)
                .textContentType(.creditCardNumber)
                .keyboardType(.numberPad)
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.card)
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(AppTheme.stroke, lineWidth: 1))
                )
            Button {
                Task { await bindBonusCard() }
            } label: {
                if bonusCardBusy {
                    ProgressView()
                        .tint(.white)
                        .frame(maxWidth: .infinity)
                } else {
                    Text("Привязать для бонусов")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.accent)
            .disabled(bonusCardBusy || bonusCardPAN.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            if let boundBonusLast4 {
                Text("Привязано: •••• \(boundBonusLast4)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            if let bonusCardStatus {
                Text(bonusCardStatus)
                    .font(.caption)
                    .foregroundStyle(AppTheme.accent)
            }
            if let bonusCardError {
                Text(bonusCardError)
                    .font(.caption)
                    .foregroundStyle(.red.opacity(0.9))
            }
        }
        .padding(.top, 4)
    }

    @MainActor
    private func bindBonusCard() async {
        bonusCardError = nil
        bonusCardStatus = nil
        let raw = bonusCardPAN.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return }
        bonusCardBusy = true
        defer { bonusCardBusy = false }
        do {
            let r = try await MobileWalletAPI.bindCardFingerprint(pan: raw)
            bonusCardPAN = ""
            boundBonusLast4 = r.last4
            bonusCardStatus = "Ок: алгоритм \(r.hashAlgorithm), кошелёк совпадает с вашим аккаунтом."
        } catch {
            bonusCardError = error.localizedDescription
        }
    }
}
