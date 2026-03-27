import SwiftUI

/// Статус сессии стенда SERVIO: `flowStep`, сообщение бэкенда, id сессии.
struct FuelingStandStatusCard: View {
    let session: FuelingSessionDTO?
    let modeSubtitle: String
    var flowNote: String? = nil

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .foregroundStyle(AppTheme.accent)
                    Text("Стенд / SERVIO")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                }
                Text(modeSubtitle)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)

                if let flowNote, !flowNote.isEmpty {
                    Text(flowNote)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let session {
                    row("Сессия", shortId(session.sessionId))
                    if let status = session.status, !status.isEmpty {
                        row("Статус", status)
                    }
                    if let step = session.flowStep, !step.isEmpty {
                        row("Шаг (flowStep)", step)
                    }
                    if let col = session.columnPrice, col > 0 {
                        row("Цена колонки", String(format: "%.2f ₽/л", col))
                    }
                    if let msg = session.message, !msg.isEmpty {
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text("Нет активной сессии — нажмите «Заправить колонку».")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                }
            }
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.textMuted)
            Spacer()
            Text(value)
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
                .multilineTextAlignment(.trailing)
        }
    }

    private func shortId(_ id: String) -> String {
        if id.count <= 12 { return id }
        return String(id.prefix(8)) + "…"
    }
}
