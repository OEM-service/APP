import SwiftUI
import UIKit

/// Нижняя панель вкладок с «пилюлей» на выбранном пункте и опциональным бейджем на «Связь».
struct PillTabBar: View {
    @Binding var selection: Int
    var inboxUnread: Int

    private let items: [(title: String, icon: String)] = [
        ("Главная", "house.fill"),
        ("Связь", "message.fill"),
        ("Сервисы", "gearshape.fill"),
        ("Кошелёк", "creditcard.fill"),
        ("Путь", "dice.fill"),
    ]

    private struct PillTabBarItem: View {
        @Binding var selection: Int
        let index: Int
        let title: String
        let icon: String
        let inboxUnread: Int

        var isSelected: Bool { selection == index }

        var body: some View {
            Button {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                    selection = index
                }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                ZStack(alignment: .topTrailing) {
                    VStack(spacing: 4) {
                        Image(systemName: icon)
                            .font(.system(size: 20, weight: .semibold))
                            .frame(height: 22)
                        Text(title)
                            .font(.caption2.weight(.medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(minWidth: 52)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 8)
                    .foregroundStyle(isSelected ? AppTheme.accent : AppTheme.textMuted)
                    .background {
                        if isSelected {
                            Capsule(style: .continuous)
                                .fill(AppTheme.tabBarSelected)
                                .padding(.horizontal, 2)
                                .padding(.vertical, 4)
                        }
                    }

                    if index == 1, inboxUnread > 0 {
                        Text(inboxUnread > 99 ? "99+" : "\(inboxUnread)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, inboxUnread > 9 ? 5 : 6)
                            .padding(.vertical, 2)
                            .background(Capsule(style: .continuous).fill(AppTheme.accent))
                            .offset(x: 10, y: -4)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(0..<items.count, id: \.self) { index in
                    PillTabBarItem(
                        selection: $selection,
                        index: index,
                        title: items[index].title,
                        icon: items[index].icon,
                        inboxUnread: inboxUnread
                    )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
        }
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(AppTheme.card)
                .shadow(color: Color.black.opacity(0.08), radius: 20, y: 6)
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(AppTheme.stroke, lineWidth: 1)
                )
        )
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
    }
}
