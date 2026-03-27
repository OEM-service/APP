import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var vm: FuelingViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Заправка")
                        .font(.largeTitle.bold())
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("онлайн")
                        .font(.title2.weight(.medium))
                        .foregroundStyle(AppTheme.accent)
                }
                .padding(.top, 8)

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
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                                Color(red: 0.08, green: 0.14, blue: 0.22),
                                Color(red: 0.04, green: 0.08, blue: 0.16),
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
                .stroke(AppTheme.stroke.opacity(0.5), lineWidth: 3)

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
