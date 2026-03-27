import SwiftUI
import UIKit

struct MessengerThreadView: View {
    let threadId: String
    let title: String

    @State private var messages: [ChatMessageRow] = []
    @State private var input = ""
    @State private var isSending = false
    @State private var errorText: String?
    @State private var poll: Task<Void, Never>?

    private var me: String { AssistantSettings.registeredClientId }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(messages) { m in
                            bubble(m)
                                .id(m.id)
                        }
                    }
                    .padding(16)
                }
                .onChange(of: messages.count) { _, _ in
                    if let last = messages.last?.id {
                        withAnimation { proxy.scrollTo(last, anchor: .bottom) }
                    }
                }
            }

            if let errorText {
                Text(errorText)
                    .font(.caption)
                    .foregroundStyle(Color.red.opacity(0.9))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
            }

            HStack(alignment: .bottom, spacing: 10) {
                TextField("Сообщение…", text: $input, axis: .vertical)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.card))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(AppTheme.stroke, lineWidth: 1))
                    .lineLimit(1 ... 6)
                    .foregroundStyle(AppTheme.textPrimary)

                Button {
                    Task { await send() }
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(AppTheme.accent)
                }
                .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
            }
            .padding(16)
            .background(AppTheme.pageBackground)
        }
        .background(AppTheme.pageBackground.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            poll?.cancel()
            poll = Task {
                while !Task.isCancelled {
                    await refresh()
                    try? await Task.sleep(nanoseconds: 2_500_000_000)
                }
            }
        }
        .onDisappear {
            poll?.cancel()
            poll = nil
        }
        .task {
            await refresh()
        }
    }

    @ViewBuilder
    private func bubble(_ m: ChatMessageRow) -> some View {
        let mine = m.isFromUser(me: me)
        HStack {
            if mine { Spacer(minLength: 40) }
            VStack(alignment: mine ? .trailing : .leading, spacing: 4) {
                Text(m.body)
                    .font(.body)
                    .foregroundStyle(AppTheme.textPrimary)
                Text(m.createdAt.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textMuted)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(mine ? AppTheme.accent.opacity(0.35) : AppTheme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppTheme.stroke, lineWidth: 1)
            )
            if !mine { Spacer(minLength: 40) }
        }
    }

    private func refresh() async {
        do {
            try await AssistantClient.ensureRegistered()
            let list = try await MobileChatAPI.listMessages(threadId: threadId, afterId: 0, limit: 120)
            await MainActor.run {
                messages = list.sorted { $0.id < $1.id }
                errorText = nil
            }
        } catch {
            await MainActor.run { errorText = error.localizedDescription }
        }
    }

    private func send() async {
        let t = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        input = ""
        isSending = true
        defer { isSending = false }
        do {
            _ = try await MobileChatAPI.sendText(threadId: threadId, body: t)
            await refresh()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } catch {
            errorText = error.localizedDescription
        }
    }
}
