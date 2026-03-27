import SwiftUI
import UIKit

// Legacy variant kept for compatibility with pbxproj.
// It is intentionally excluded from compilation to avoid duplicate type definitions.
#if false

struct HomeView: View {
    @EnvironmentObject private var vm: FuelingViewModel
    var onOpenMap: () -> Void = {}

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Главная")
                        .font(.largeTitle.bold())
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("онлайн-заправка и бонусы")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(AppTheme.accent)
                }
                .padding(.top, 8)

                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.75, green: 0.12, blue: 0.2),
                                Color(red: 0.12, green: 0.22, blue: 0.55),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 112)
                    .overlay(alignment: .leading) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Бонусы партнёров")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.9))
                            Text("Ваш баланс")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.85))
                            Text("0 бонусов")
                                .font(.title2.bold())
                                .foregroundStyle(.white)
                        }
                        .padding(20)
                    }
                    .shadow(color: Color.black.opacity(0.12), radius: 12, y: 4)

                Text("Оплатите топливо в приложении и заправляйтесь без очереди в кассу.")
                    .font(.body)
                    .foregroundStyle(AppTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)

                InteractiveMapTeaser()
                    .frame(height: 220)
                    .padding(.vertical, 8)

                GlassCard {
                    HStack(spacing: 16) {
                        statCell(value: "6 000+", title: "точек", icon: "mappin.circle.fill")
                        Divider().frame(height: 44).background(AppTheme.stroke)
                        statCell(value: "24/7", title: "поддержка", icon: "headphones")
                        Divider().frame(height: 44).background(AppTheme.stroke)
                        statCell(value: "QR", title: "колонка", icon: "qrcode")
                    }
                }

                PrimaryButton("Выбрать АЗС рядом", icon: "location.fill") {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    vm.goPickStation()
                }
                .padding(.top, 8)

                PrimaryButton("На карте выбрать АЗС", icon: "map.fill") {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onOpenMap()
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
    }

    private func statCell(value: String, title: String, icon: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(AppTheme.accent)
            Text(value)
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.textMuted)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Условная «карта»: пульсирующие точки — можно тапнуть для лёгкой вибрации
private struct InteractiveMapTeaser: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.92, green: 0.94, blue: 0.96),
                                Color(red: 0.86, green: 0.9, blue: 0.93),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(AppTheme.stroke, lineWidth: 1)
                    )

                Path { p in
                    p.move(to: CGPoint(x: 40, y: 160))
                    p.addQuadCurve(to: CGPoint(x: 200, y: 80), control: CGPoint(x: 120, y: 140))
                    p.addQuadCurve(to: CGPoint(x: 300, y: 140), control: CGPoint(x: 250, y: 60))
                }
                .stroke(AppTheme.accent.opacity(0.25), lineWidth: 3)

                ForEach(0..<4, id: \.self) { i in
                    let x = [80, 200, 260, 140][i]
                    let y = [100, 70, 150, 170][i]
                    let phase = t + Double(i) * 0.7
                    Circle()
                        .fill(AppTheme.accent.opacity(0.35))
                        .frame(width: 28 + CGFloat(i) * 4, height: 28 + CGFloat(i) * 4)
                        .scaleEffect(1 + 0.06 * sin(phase * 2))
                        .position(x: CGFloat(x), y: CGFloat(y))
                        .onTapGesture {
                            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                        }
                }

                Image(systemName: "location.north.circle.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(AppTheme.accent)
                    .position(x: 200, y: 120)
            }
        }
    }
}

#endif
