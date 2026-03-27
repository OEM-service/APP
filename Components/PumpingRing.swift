import SwiftUI

/// Анимированное кольцо «идёт заправка»
struct PumpingRing: View {
    var progress: Double
    var pulse: Bool

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppTheme.stroke, lineWidth: 14)
                .frame(width: 200, height: 200)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    AngularGradient(
                        colors: [AppTheme.accent, AppTheme.accentSecondary, AppTheme.accent],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .frame(width: 200, height: 200)
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.25), value: progress)

            Image(systemName: "fuelpump.fill")
                .font(.system(size: 44))
                .foregroundStyle(
                    LinearGradient(
                        colors: [AppTheme.accent, AppTheme.accentSecondary],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .scaleEffect(pulse ? 1.08 : 1.0)
                .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: pulse)
        }
    }
}
