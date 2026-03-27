import SwiftUI
import Combine

struct IncomingCallBanner: View {
    @EnvironmentObject private var calls: CallCoordinator

    var body: some View {
        if let c = calls.pendingIncoming, !calls.isInCall {
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    Image(systemName: "phone.arrow.down.left.fill")
                        .font(.title2)
                        .foregroundStyle(AppTheme.accent)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Входящий звонок")
                            .font(.headline)
                        Text((c.video ?? true) ? "Видео" : "Аудио")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Отклонить", role: .destructive) {
                        Task { await calls.rejectIncoming() }
                    }
                    .buttonStyle(.bordered)
                    Button("Ответить") {
                        Task { await calls.acceptIncoming() }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppTheme.accent)
                }
                .padding(14)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(AppTheme.stroke, lineWidth: 1)
                )
                .padding(.horizontal, 12)
                .padding(.top, 8)
                Spacer()
            }
            .transition(.move(edge: .top).combined(with: .opacity))
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: calls.pendingIncoming?.id)
        }
    }
}

struct ActiveCallOverlay: View {
    @EnvironmentObject private var calls: CallCoordinator

    var body: some View {
        if calls.isInCall {
            ZStack {
                Color.black.opacity(0.94).ignoresSafeArea()
                VStack(spacing: 16) {
                    Text("Вызов")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    if let name = calls.activeRoomName {
                        Text(name)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }
                    if let err = calls.lastError, !err.isEmpty {
                        Text(err)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                    }

                    if let r = calls.remoteVideoTrack {
                        LiveKitVideoTrackView(track: r)
                            .frame(maxHeight: 320)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    } else {
                        Text("Ожидаем поток собеседника…")
                            .foregroundStyle(.secondary)
                            .frame(height: 120)
                    }

                    if let l = calls.localVideoTrack {
                        LiveKitVideoTrackView(track: l)
                            .frame(height: 110)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(alignment: .topLeading) {
                                Text("Вы")
                                    .font(.caption2)
                                    .padding(6)
                                    .background(.black.opacity(0.45))
                                    .cornerRadius(6)
                                    .padding(6)
                            }
                    }

                    Button(role: .destructive) {
                        Task { await calls.hangUp() }
                    } label: {
                        Label("Завершить", systemImage: "phone.down.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.red.opacity(0.85))
                    .padding(.horizontal, 24)
                }
                .padding(20)
            }
            .onReceive(Timer.publish(every: 0.35, on: .main, in: .common).autoconnect()) { _ in
                calls.refreshTracks()
            }
        }
    }
}
