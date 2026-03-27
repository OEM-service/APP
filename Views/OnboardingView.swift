import SwiftUI
import UIKit

/// Первый запуск: автоматически `GET /api/v1/public/app-config` → регистрация на `/api/v1/mobile/register`.
struct OnboardingView: View {
    @EnvironmentObject private var session: SessionGate
    @State private var phase: Phase = .connecting
    @State private var manualURL = ""
    @State private var showAdvanced = false

    private enum Phase: Equatable {
        case idle
        case connecting
        case failed(String)
    }

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Онлайн заправка")
                            .font(.largeTitle.bold())
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Чат, звонки и карта АЗС")
                            .font(.title3)
                            .foregroundStyle(AppTheme.accent)
                        Text("Подключение к серверу выполняется автоматически. Адрес из админки (`publicApiBaseUrl`) приходит с бэка — вводить URL вручную не нужно.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 24)

                    GlassCard {
                        VStack(alignment: .leading, spacing: 16) {
                            if phase == .connecting {
                                HStack(spacing: 12) {
                                    ProgressView()
                                    Text("Получаем настройки и регистрируем устройство…")
                                        .font(.subheadline)
                                        .foregroundStyle(AppTheme.textMuted)
                                }
                            }

                            if case let .failed(msg) = phase {
                                Text(msg)
                                    .font(.footnote)
                                    .foregroundStyle(Color.red.opacity(0.9))
                                    .fixedSize(horizontal: false, vertical: true)
                                PrimaryButton("Повторить", icon: "arrow.clockwise") {
                                    Task { await runAutoConnect() }
                                }
                                .disabled(phase == .connecting)
                            }

                            DisclosureGroup(isExpanded: $showAdvanced) {
                                TextField(AppBackendConfig.bundledBootstrapBaseURL, text: $manualURL)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .keyboardType(.URL)
                                    .padding(14)
                                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.card))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(AppTheme.stroke, lineWidth: 1)
                                    )
                                    .foregroundStyle(AppTheme.textPrimary)
                                PrimaryButton("Подключиться с этим адресом", icon: "link") {
                                    Task { await registerWithManualURL() }
                                }
                                .disabled(phase == .connecting)
                            } label: {
                                Text("Другой сервер (отладка)")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AppTheme.textPrimary)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Label("В админке `/admin` задайте публичный URL API — приложение подхватит его само.", systemImage: "gearshape.2")
                        Label("Для звонков на сервере нужен LiveKit.", systemImage: "video.fill")
                        Label("Карта АЗС: публичный API /map/bbox.", systemImage: "map.fill")
                    }
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 40)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .task {
            manualURL = AssistantSettings.backendBaseURL
            await runAutoConnect()
        }
    }

    private func runAutoConnect() async {
        phase = .connecting
        do {
            try await AppBootstrap.resolveAndPersistBackendURL()
            try await AssistantClient.register()
            session.markRegistered()
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            phase = .idle
        } catch let e as AssistantClientError {
            phase = .failed(e.errorDescription ?? "Ошибка регистрации")
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    private func registerWithManualURL() async {
        phase = .connecting
        AssistantSettings.backendBaseURL = manualURL
        await runAutoConnect()
    }
}

#Preview {
    OnboardingView()
        .environmentObject(SessionGate())
}
