import SwiftUI

struct AssistantChatView: View {
    @State private var messages: [ChatBubble] = [
        ChatBubble(role: .assistant, text: "Здравствуйте! Я помогу по заправкам, бонусам и приложению. Напишите вопрос."),
    ]
    @State private var input = ""
    @State private var isSending = false
    @State private var errorText: String?
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            ForEach(messages) { m in
                                bubble(m)
                                    .id(m.id)
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: messages.count) { _ in
                        if let last = messages.last?.id {
                            withAnimation { proxy.scrollTo(last, anchor: .bottom) }
                        }
                    }
                }

                if let err = errorText {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(Color.red.opacity(0.9))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 4)
                }

                HStack(alignment: .bottom, spacing: 10) {
                    TextField("Сообщение…", text: $input, axis: .vertical)
                        .textFieldStyle(.plain)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.card))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(AppTheme.stroke, lineWidth: 1))
                        .lineLimit(1 ... 5)

                    Button {
                        Task { await send() }
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 36))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(AppTheme.accent)
                    }
                    .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
                }
                .padding(16)
                .background(AppTheme.bgBottom.opacity(0.98))
            }
            .background(AppTheme.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Помощник")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .foregroundStyle(AppTheme.accent)
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button("Новый чат") {
                        AssistantSettings.resetConversation()
                        messages = [
                            ChatBubble(role: .assistant, text: "Новый диалог. Чем помочь?"),
                        ]
                        errorText = nil
                    }
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.accent)
                }
            }
            .sheet(isPresented: $showSettings) {
                AssistantSettingsSheet()
            }
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func bubble(_ m: ChatBubble) -> some View {
        HStack {
            if m.role == .user { Spacer(minLength: 48) }
            Text(m.text)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(m.role == .user ? AppTheme.accent.opacity(0.35) : AppTheme.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(AppTheme.stroke, lineWidth: 1)
                )
                .foregroundStyle(AppTheme.textPrimary)
            if m.role == .assistant { Spacer(minLength: 48) }
        }
    }

    private func send() async {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        input = ""
        errorText = nil
        messages.append(ChatBubble(role: .user, text: text))
        isSending = true
        defer { isSending = false }

        do {
            let res = try await AssistantClient.sendChat(message: text)
            messages.append(ChatBubble(role: .assistant, text: res.reply))
        } catch {
            errorText = error.localizedDescription
            messages.append(
                ChatBubble(
                    role: .assistant,
                    text: "Не удалось связаться с сервисом. Проверьте URL в настройках и что запущен client-assistant-api (\(AssistantSettings.baseURL))."
                )
            )
        }
    }
}

private struct ChatBubble: Identifiable {
    enum Role { case user, assistant }
    let id = UUID()
    let role: Role
    let text: String
}

private struct AssistantSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var baseURL = AssistantSettings.baseURL
    @State private var bearer = AssistantSettings.bearerToken
    @State private var externalId = AssistantSettings.externalId

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Ключ OpenAI задаётся только на сервере в `.env` (`OPENAI_API_KEY`). В приложение его не вставляйте — его смогут извлечь из IPA.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("Сервер client-assistant-api") {
                    TextField("Базовый URL", text: $baseURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Bearer (если задан ASSISTANT_SERVER_SECRET)", text: $bearer)
                    TextField("external_id пользователя", text: $externalId)
                        .textInputAutocapitalization(.never)
                }
                Section("Симулятор") {
                    Text("С Mac на `http://127.0.0.1:8093` обычно достаточно. На реальном iPhone укажите IP вашего Mac в Wi‑Fi или используйте HTTPS через туннель.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Настройки API")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") {
                        AssistantSettings.baseURL = baseURL
                        AssistantSettings.bearerToken = bearer
                        AssistantSettings.externalId = externalId
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    AssistantChatView()
}
