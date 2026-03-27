import SwiftUI
import UIKit

struct ConfigureView: View {
    @EnvironmentObject private var vm: FuelingViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Button {
                        vm.goPickColumn()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(AppTheme.accent)
                    }
                    Text("Настройка заправки")
                        .font(.title2.bold())
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                }
                .padding(.top, 12)

                if let s = vm.selectedStation {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(s.name)
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(s.address)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textMuted)
                        }
                    }
                }

                if let c = vm.selectedTrkColumn {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Товар и остаток")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textMuted)
                        GlassCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Колонка №\(c.fuellingPointId)")
                                    .font(.headline)
                                    .foregroundStyle(AppTheme.textPrimary)

                                HStack {
                                    Text(c.fuelName ?? "Топливо")
                                        .font(.subheadline)
                                        .foregroundStyle(AppTheme.textMuted)
                                    Spacer()
                                    Text(MoneyFormat.rub(vm.pricePerLiter) + "/л")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(AppTheme.accent)
                                }

                                if vm.maxSelectableLiters > 0 {
                                    Text("Остаток по ТРК: \(Int(vm.maxSelectableLiters)) л")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textMuted)
                                } else {
                                    Text("Остаток по ТРК: —")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textMuted)
                                }
                            }
                        }
                    }
                } else {
                    Text("Сначала выберите колонку.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textMuted)
                }

                Text("Объём, л")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textMuted)
                    .padding(.top, 8)

                GlassCard {
                    VStack(spacing: 16) {
                        HStack {
                            Text(String(format: "%.0f л", vm.liters))
                                .font(.system(size: 42, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.textPrimary)
                            Spacer()
                            Text(MoneyFormat.rub(vm.estimatedTotal))
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(AppTheme.accent)
                        }

                        Slider(
                            value: $vm.liters,
                            in: vm.effectiveMinLiters...max(vm.effectiveMinLiters, vm.maxSelectableLiters),
                            step: 1
                        )
                        .tint(AppTheme.accent)

                        HStack {
                            quickLiter(15)
                            quickLiter(25)
                            quickLiter(40)
                            quickLiter(55)
                        }
                        if vm.maxSelectableLiters > 0 {
                            Text("Ограничение по остатку: до \(Int(vm.maxSelectableLiters)) л")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textMuted)
                                .padding(.top, 4)
                        } else {
                            Text("Остаток в ТРК не задан — заправка будет недоступна.")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textMuted)
                                .padding(.top, 4)
                        }
                    }
                }

                if vm.standAPIEnabled {
                    FuelingStandStatusCard(
                        session: vm.standSession,
                        modeSubtitle: vm.standModeSubtitle,
                        flowNote: vm.standFlowNote
                    )
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Параметры стенда")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.textPrimary)

                            Text("АЗС для SERVIO: №\(vm.standAzsNumber)")
                                .font(.subheadline)

                            if let col = vm.selectedTrkColumn {
                                Text("Колонка ТРК: №\(col.fuellingPointId) · статус \(col.status)")
                                    .font(.subheadline)
                                Text("Товар в SERVIO: \(col.fuelName ?? "—") · код \(col.item ?? "—")")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textMuted)
                            } else {
                                Text("Колонка не выбрана.")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textMuted)
                            }
                        }
                    }
                    if let err = vm.standError {
                        Text(err)
                            .font(.caption)
                            .foregroundStyle(.red.opacity(0.9))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                PrimaryButton("Заправить колонку", icon: "drop.fill") {
                    vm.startPumping()
                }
                .padding(.top, 8)
                .disabled(
                    vm.selectedTrkColumn == nil
                    || vm.selectedTrkColumn?.status != 0
                    || vm.maxSelectableLiters < vm.effectiveMinLiters
                    || vm.trkLoading
                )

                Text(
                    vm.standAPIEnabled
                        ? "Запросы: create → run-prepay → end → sync-actual → correction. Статус и flowStep — в карточке выше."
                        : "Демо без API: зарегистрируйте устройство в настройках сервера для сценария со стендом."
                )
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func quickLiter(_ v: Double) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                let cap = vm.maxSelectableLiters
                if cap > 0 {
                    vm.liters = min(v, cap)
                    if vm.liters < vm.effectiveMinLiters { vm.liters = vm.effectiveMinLiters }
                } else {
                    vm.liters = max(v, vm.effectiveMinLiters)
                }
            }
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        } label: {
            Text("\(Int(v)) л")
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    Capsule().fill(AppTheme.card).overlay(Capsule().stroke(AppTheme.stroke, lineWidth: 1))
                )
                .foregroundStyle(AppTheme.textPrimary)
        }
        .buttonStyle(.plain)
    }
}

private struct FuelChip: View {
    let type: FuelType
    let selected: Bool
    let price: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: type.icon)
                    .font(.title2)
                Text(type.rawValue)
                    .font(.headline)
                Text(price + "/л")
                    .font(.caption)
                    .foregroundStyle(selected ? .black.opacity(0.6) : AppTheme.textMuted)
            }
            .padding(16)
            .frame(width: 130, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(selected ? AppTheme.accent : AppTheme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(selected ? AppTheme.accent : AppTheme.stroke, lineWidth: selected ? 0 : 1)
                    )
            )
            .foregroundStyle(selected ? .black.opacity(0.85) : AppTheme.textPrimary)
            .scaleEffect(selected ? 1.02 : 1)
        }
        .buttonStyle(.plain)
    }
}
