import SwiftUI

// Legacy variant kept for compatibility with pbxproj.
// It is intentionally excluded from compilation to avoid duplicate type definitions.
#if false

struct DoneView: View {
    @EnvironmentObject private var vm: FuelingViewModel
    let totalRub: Decimal
    let liters: Double

    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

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
                    row("Объём", String(format: "%.0f л", liters))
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

            PrimaryButton("На главную", icon: "house.fill") {
                vm.goHome()
            }

            Spacer()
        }
        .padding(24)
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.65)) {
                scale = 1
                opacity = 1
            }
        }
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

#endif
