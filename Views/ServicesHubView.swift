import SwiftUI

/// Сетка «Сервисы» как на референсе. «Заправка» открывает карту АЗС.
struct ServicesHubView: View {
    @EnvironmentObject private var vm: FuelingViewModel
    @EnvironmentObject private var session: SessionGate
    @Binding var tabSelection: Int

    private let cols = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: cols, spacing: 14) {
                    NavigationLink {
                        StationMapView(onFinishedPick: { tabSelection = 0 })
                            .environmentObject(vm)
                    } label: {
                        tileLabel("Заправка", "fuelpump.fill", disabled: false)
                    }
                    .buttonStyle(.plain)

                    disabledTile("Авиабилеты", "airplane")
                    disabledTile("Доставка", "shippingbox.fill")
                    disabledTile("Сертификаты", "rosette")
                    disabledTile("Страхование", "shield.fill")
                    disabledTile("Бизнес-залы", "clock.badge.checkmark")
                    disabledTile("Оплата мобильной связи", "phone.fill")

                    NavigationLink {
                        ProfileView()
                            .environmentObject(session)
                    } label: {
                        tileLabel("Профиль", "person.fill", disabled: false)
                    }
                    .buttonStyle(.plain)

                    Button {
                        tabSelection = 4
                    } label: {
                        tileLabel("Путь", "dice.fill", disabled: false)
                    }
                    .buttonStyle(.plain)
                }
                .padding(20)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppTheme.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Сервисы")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private func disabledTile(_ title: String, _ icon: String) -> some View {
        tileLabel(title, icon, disabled: true)
    }

    private func tileLabel(_ title: String, _ icon: String, disabled: Bool) -> some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(disabled ? AppTheme.accentSoft.opacity(0.45) : AppTheme.accentSoft)
                    .frame(width: 52, height: 52)
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(disabled ? AppTheme.textMuted : AppTheme.accent)
            }
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(disabled ? AppTheme.textMuted : AppTheme.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.card)
                .shadow(color: Color.black.opacity(0.05), radius: 10, y: 3)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(AppTheme.stroke, lineWidth: 1)
                )
        )
    }
}
