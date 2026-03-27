import SwiftUI

struct DoneView: View {
    @EnvironmentObject private var vm: FuelingViewModel
    let totalRub: Decimal
    let liters: Double

    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
            ZStack {
                Circle()
                    .fill(AppTheme.accent.opacity(0.2))
                    .frame(width: 120, height: 120)
                    .scaleEffect(scale)
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 88))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppTheme.accent, AppTheme.accentSecondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .scaleEffect(scale)
                    .opacity(opacity)
            }

            Text("Готово!")
                .font(.largeTitle.bold())
                .foregroundStyle(AppTheme.textPrimary)

            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    row("Станция", vm.selectedStation?.name ?? "—")
                    row("Топливо", vm.fuelType.rawValue)
                    row("Объём", formatLiters(liters))
                    Divider().background(AppTheme.stroke)
                    HStack {
                        Text("К оплате")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)
                        Spacer()
                        Text(MoneyFormat.rub(totalRub))
                            .font(.title2.bold())
                            .foregroundStyle(AppTheme.accent)
                    }
                }
            }

            if vm.standAPIEnabled, let s = vm.standSession {
                FuelingStandStatusCard(
                    session: s,
                    modeSubtitle: "Итог сессии на бэкенде",
                    flowNote: vm.standFlowNote
                )
            }

            PrimaryButton("На главную", icon: "house.fill") {
                vm.goHome()
            }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
            .padding(.vertical, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.65)) {
                scale = 1
                opacity = 1
            }
        }
    }

    private func formatLiters(_ x: Double) -> String {
        let r = (x * 100).rounded() / 100
        if abs(r - r.rounded()) < 0.001 {
            return String(format: "%.0f л", r)
        }
        return String(format: "%.2f л", r)
    }

    private func row(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k)
                .foregroundStyle(AppTheme.textMuted)
            Spacer()
            Text(v)
                .fontWeight(.medium)
                .foregroundStyle(AppTheme.textPrimary)
        }
        .font(.subheadline)
    }
}
