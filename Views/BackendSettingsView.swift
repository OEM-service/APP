import SwiftUI

/// URL бэкенда (из `app-config`), синхронизация, перерегистрация, сброс.
struct BackendSettingsView: View {
    @EnvironmentObject private var session: SessionGate
    @Environment(\.dismiss) private var dismiss
    @State private var backendURL = AssistantSettings.backendBaseURL
    @State private var clientIdDisplay = AssistantSettings.registeredClientId
    @State private var statusText: String?
    @State private var isWorking = false

    var body: some View {
        Form {
            Section {
                Text("Бэкенд online-fueling-backend-go. Канонический адрес задаётся в админке (publicApiBaseUrl) и приходит через GET /api/v1/public/app-config.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Текущий API") {
                Text(backendURL)
                    .font(.caption)
                    .textSelection(.enabled)
                if !AssistantSettings.hasPersistedBackendBaseURL {
                    Text("Используется встроенный адрес из сборки (Info.plist `APIBaseURL`).")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Button("Синхронизировать с сервером (app-config)") {
                    Task { await syncFromServer() }
                }
                .disabled(isWorking)
                Button("Сбросить на встроенный адрес") {
                    AssistantSettings.resetBackendBaseURLToBundled()
                    backendURL = AssistantSettings.backendBaseURL
                    statusText = "Сброшено. При следующем запросе снова подтянется app-config."
                }
                .disabled(isWorking)
            }
            Section("Регистрация устройства") {
                if !clientIdDisplay.isEmpty {
                    LabeledContent("client_id") {
                        Text(clientIdDisplay).font(.caption).textSelection(.enabled)
                    }
                }
                Button("Перерегистрировать устройство") {
                    Task { await reregister() }
                }
                .disabled(isWorking)
                Button("Сбросить токен и client_id", role: .destructive) {
                    clientIdDisplay = ""
                    statusText = nil
                    session.logout()
                }
                .disabled(isWorking)
            }
            if let s = statusText {
                Section {
                    Text(s).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Section("Ручной URL (отладка)") {
                TextField("Базовый URL", text: $backendURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Сервер")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Готово") {
                    AssistantSettings.backendBaseURL = backendURL
                    dismiss()
                }
            }
        }
    }

    private func syncFromServer() async {
        isWorking = true
        statusText = nil
        defer { isWorking = false }
        do {
            try await AppBootstrap.resolveAndPersistBackendURL()
            backendURL = AssistantSettings.backendBaseURL
            statusText = "Адрес обновлён: \(backendURL)"
        } catch {
            statusText = error.localizedDescription
        }
    }

    private func reregister() async {
        isWorking = true
        statusText = nil
        defer { isWorking = false }
        AssistantSettings.clearMobileRegistration()
        clientIdDisplay = ""
        do {
            try await AppBootstrap.resolveAndPersistBackendURL()
            backendURL = AssistantSettings.backendBaseURL
            try await AssistantClient.register()
            clientIdDisplay = AssistantSettings.registeredClientId
            statusText = "Регистрация выполнена."
        } catch let e as AssistantClientError {
            statusText = e.errorDescription
        } catch {
            statusText = error.localizedDescription
        }
    }
}
