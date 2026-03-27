import SwiftUI

#if canImport(LiveKit)
// LiveKit integration is optional: if the package/module isn't linked, we compile a stub view instead.
import LiveKit

/// Обёртка над `VideoView` из LiveKit (нужен пакет `client-sdk-swift`).
struct LiveKitVideoTrackView: UIViewRepresentable {
    let track: VideoTrack?

    func makeUIView(context: Context) -> VideoView {
        let v = VideoView()
        v.layoutMode = .fill
        v.track = track
        return v
    }

    func updateUIView(_ uiView: VideoView, context: Context) {
        uiView.track = track
    }
}
#else
/// Заглушка предпросмотра, если LiveKit не подключен (`VideoTrack` — в `CallCoordinator.swift`).
struct LiveKitVideoTrackView: View {
    let track: VideoTrack?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.black.opacity(0.3))
            Text(track == nil ? "Нет видео потока" : "LiveKit не подключен")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.85))
        }
    }
}
#endif
