import SwiftUI
import UIKit

struct ProfileView: View {
    @EnvironmentObject private var session: SessionGate
    @State private var displayName = ""
    @State private var hideFromDir = false
    @State private var status: String?
    @State private var isSaving = false

    var body: some View {
        Form {
            Section {
                Text("Имя и профиль синхронизируются с бэкендом (`/me/profile`).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Как вас видят") {
                TextField("Отображаемое имя", text: $displayName)
                Toggle("Скрыть из справочника", isOn: $hideFromDir)
                Button("Сохранить") {
                    Task { await save() }
                }
                .disabled(isSaving)
            }
            Section("Аккаунт") {
                LabeledContent("client_id") {
                    Text(AssistantSettings.registeredClientId)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                }
                Button("Скопировать ID") {
                    UIPasteboard.general.string = AssistantSettings.registeredClientId
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
            }
            if let status {
                Section { Text(status).font(.footnote).foregroundStyle(.secondary) }
            }
            Section {
                Button("Выйти из аккаунта", role: .destructive) {
                    session.logout()
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Профиль")
        .task { await loadMe() }
    }

    private func loadMe() async {
        do {
            try await AssistantClient.ensureRegistered()
            let me = try await MobileProfileAPI.me()
            await MainActor.run {
                displayName = me.displayName
                hideFromDir = me.settings?.hideFromDirectory ?? false
            }
        } catch {
            await MainActor.run { status = error.localizedDescription }
        }
    }

    private func save() async {
        isSaving = true
        status = nil
        defer { isSaving = false }
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try await MobileProfileAPI.patchProfile(
                displayName: trimmed.isEmpty ? "" : trimmed,
                hideFromDirectory: hideFromDir
            )
            status = "Сохранено."
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        } catch {
            status = error.localizedDescription
        }
    }
}
