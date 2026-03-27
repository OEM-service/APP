import SwiftUI

enum AppTheme {
    static let bgTop = Color(red: 0.06, green: 0.09, blue: 0.18)
    static let bgBottom = Color(red: 0.02, green: 0.05, blue: 0.12)
    static let accent = Color(red: 0.25, green: 0.78, blue: 0.92)
    static let accentSoft = accent.opacity(0.2)
    static let accentSecondary = Color(red: 0.45, green: 0.55, blue: 1.0)
    static let danger = Color.red
    static let card = Color.white.opacity(0.08)
    static let tabBarSelected = accent
    static let stroke = Color.white.opacity(0.14)
    static let textPrimary = Color.white
    static let textMuted = Color.white.opacity(0.65)
    static let pageBackground = Color.white.opacity(0.04)

    static let backgroundGradient = LinearGradient(
        colors: [bgTop, bgBottom],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
