import SwiftUI
import UIKit

/// Экран «Связь»: активные комнаты, поиск, превью «Вы: …», бейджи непрочитанных.
struct MessengerThreadsView: View {
    @Binding var inboxUnreadTotal: Int

    @State private var threads: [ChatThreadRow] = []
    @State private var isLoading = true
    @State private var errorText: String?
    @State private var search = ""
    @State private var showCallSheet = false

    private var filtered: [ChatThreadRow] {
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return threads }
        return threads.filter { t in
            displayTitle(t).lowercased().contains(q)
                || t.id.lowercased().contains(q)
                || (t.lastMessageBody ?? "").lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    activeRoomsBlock

                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(AppTheme.textMuted)
                        TextField("Поиск", text: $search)
                            .textInputAutocapitalization(.never)
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(AppTheme.card)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(AppTheme.stroke, lineWidth: 1)
                            )
                    )

                    Text("Контакты сообщества")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textMuted)

                    if isLoading && threads.isEmpty {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                    }

                    LazyVStack(spacing: 0) {
                        ForEach(filtered) { t in
                            NavigationLink(value: t.id) {
                                chatRow(t)
                            }
                            Divider().padding(.leading, 68)
                        }
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(AppTheme.card)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(AppTheme.stroke, lineWidth: 1)
                            )
                    )
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(AppTheme.pageBackground.ignoresSafeArea())
            .navigationTitle("Связь")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCallSheet = true
                    } label: {
                        Image(systemName: "phone.badge.plus")
                            .foregroundStyle(AppTheme.accent)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    } label: {
                        Image(systemName: "plus")
                            .foregroundStyle(AppTheme.accent)
                    }
                }
            }
            .navigationDestination(for: String.self) { id in
                MessengerThreadView(threadId: id, title: threads.first { $0.id == id }.map { displayTitle($0) } ?? "Чат")
            }
            .refreshable { await load() }
            .task { await load() }
            .sheet(isPresented: $showCallSheet) {
                callSheet
            }
            .overlay(alignment: .top) {
                if let errorText {
                    Text(errorText)
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .background(AppTheme.danger.opacity(0.92))
                }
            }
        }
    }

    private var activeRoomsBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Активные комнаты")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Button {
                    Task { await load() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.accent)
                }
            }
            Text("Нет активных комнат")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textMuted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 14)
                .padding(.horizontal, 14)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.card)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(AppTheme.stroke, lineWidth: 1)
                        )
                )
        }
    }

    private func chatRow(_ t: ChatThreadRow) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(AppTheme.accentSoft)
                    .frame(width: 48, height: 48)
                Image(systemName: t.kind == "group" ? "person.3.fill" : "person.fill")
                    .foregroundStyle(AppTheme.accent)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(displayTitle(t))
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(shortTime(rowTime(t)))
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                }
                Text(previewLine(t))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textMuted)
                    .lineLimit(2)
            }

            if t.unreadCount > 0 {
                Text(t.unreadCount > 99 ? "99+" : "\(t.unreadCount)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, t.unreadCount > 9 ? 6 : 7)
                    .padding(.vertical, 3)
                    .background(Capsule(style: .continuous).fill(AppTheme.accent))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    private func rowTime(_ t: ChatThreadRow) -> Date {
        t.lastMessageAt ?? t.createdAt
    }

    private func shortTime(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "HH:mm"
        return f.string(from: d)
    }

    /// Превью как в референсе: «Вы: …» для исходящих, для входящих — только текст.
    private func previewLine(_ t: ChatThreadRow) -> String {
        let rawBody = (t.lastMessageBody ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if rawBody.isEmpty {
            return fallbackSubtitle(t)
        }
        let snippet = formatPreviewSnippet(kind: t.lastMessageKind, body: rawBody)
        if t.lastMessageFromUser {
            return "Вы: \(snippet)"
        }
        return snippet
    }

    private func formatPreviewSnippet(kind: String?, body: String) -> String {
        let k = (kind ?? "").lowercased()
        if k == "audio" || k == "voice" || body.uppercased().contains("OEMVOICEMESSAGE") {
            return "Голосовое сообщение"
        }
        if k == "image" || k == "photo" {
            return "Фото"
        }
        if k == "file" {
            return "Вложение"
        }
        if body.count > 120 {
            return String(body.prefix(117)) + "…"
        }
        return body
    }

    private func fallbackSubtitle(_ t: ChatThreadRow) -> String {
        if t.kind == "direct" { return "Поддержка · личный тред" }
        return "Группа · \(t.memberCount) участн."
    }

    private var callSheet: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Звонки пока недоступны в этом сборочном контуре.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textMuted)
                }
            }
            .navigationTitle("Звонок")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { showCallSheet = false }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func displayTitle(_ t: ChatThreadRow) -> String {
        let x = t.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !x.isEmpty { return x }
        if t.kind == "direct" { return "Поддержка" }
        return String(t.id.prefix(14)) + "…"
    }

    private func load() async {
        isLoading = true
        errorText = nil
        defer { isLoading = false }
        do {
            try await AssistantClient.ensureRegistered()
            let list = try await MobileChatAPI.listThreads()
            let sum = list.reduce(0) { $0 + $1.unreadCount }
            await MainActor.run {
                threads = list
                inboxUnreadTotal = sum
            }
        } catch {
            await MainActor.run {
                errorText = error.localizedDescription
            }
        }
    }

    private func placeCall() async {
        // intentionally no-op
    }
}

#Preview {
    MessengerThreadsView(inboxUnreadTotal: .constant(0))
}
