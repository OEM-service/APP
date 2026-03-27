import SwiftUI

struct GlassCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(AppTheme.card)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(AppTheme.stroke, lineWidth: 1)
                    )
            )
    }
}
