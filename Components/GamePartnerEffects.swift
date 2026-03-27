import SwiftUI

/// Пульсирующий «ИИ-агент» — ориентир на экране игры.
struct AIGuideOrbView: View {
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.45, green: 0.85, blue: 1.0).opacity(0.9),
                            Color(red: 0.15, green: 0.35, blue: 0.95).opacity(0.35),
                        ],
                        center: .center,
                        startRadius: 2,
                        endRadius: 36
                    )
                )
                .frame(width: 56, height: 56)
                .blur(radius: pulse ? 1.2 : 0.4)
                .scaleEffect(pulse ? 1.08 : 0.94)

            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.85), AppTheme.accent.opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2
                )
                .frame(width: 50, height: 50)

            Image(systemName: "sparkles")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: AppTheme.accent.opacity(0.8), radius: 6)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.35).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

/// Объёмная «чеканка» монеты + вспышка при зачислении баллов.
struct MintCoinBurstView: View {
    let brand: GameMintBrand
    let amount: Int
    @State private var scale: CGFloat = 0.15
    @State private var glow = false
    @State private var ringRotation: Double = 0

    var body: some View {
        ZStack {
            ForEach(0..<10, id: \.self) { i in
                Capsule()
                    .fill(AppTheme.accent.opacity(0.35))
                    .frame(width: 3, height: 18)
                    .offset(y: -72)
                    .rotationEffect(.degrees(Double(i) * 36 + ringRotation))
                    .opacity(glow ? 0.9 : 0.35)
            }

            ZStack {
                Circle()
                    .fill(
                        AngularGradient(
                            colors: brandGradient,
                            center: .center
                        )
                    )
                    .shadow(color: .black.opacity(0.45), radius: 16, y: 8)

                Circle()
                    .strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.2)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 3
                    )
                    .padding(4)

                VStack(spacing: 2) {
                    brandMark
                    Text("+\(amount)")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text("бонусов")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
            .frame(width: 132, height: 132)
            .scaleEffect(scale)
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.62)) {
                scale = 1
            }
            withAnimation(.easeOut(duration: 0.45)) {
                glow = true
            }
            withAnimation(.linear(duration: 2.2)) {
                ringRotation = 40
            }
        }
    }

    private var brandGradient: [Color] {
        switch brand {
        case .gazpromneft:
            return [
                Color(red: 0.0, green: 0.35, blue: 0.75),
                Color(red: 0.1, green: 0.65, blue: 0.95),
                Color(red: 0.0, green: 0.45, blue: 0.85),
            ]
        case .magnolia:
            return [
                Color(red: 0.05, green: 0.55, blue: 0.22),
                Color(red: 1.0, green: 0.55, blue: 0.08),
                Color(red: 0.12, green: 0.65, blue: 0.28),
            ]
        }
    }

    @ViewBuilder
    private var brandMark: some View {
        switch brand {
        case .gazpromneft:
            Text("ГПН")
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
        case .magnolia:
            Text("М")
                .font(.system(size: 20, weight: .black, design: .rounded))
                .foregroundStyle(.white)
        }
    }
}
