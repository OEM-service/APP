import SwiftUI
import UIKit

/// Экран «Выберите колонку» (как в референсе Tatneft).
struct ColumnPickerView: View {
    @EnvironmentObject private var vm: FuelingViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Button {
                    vm.goPickStation()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(AppTheme.accent)
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)

            Text("Выберите колонку")
                .font(.title.bold())
                .foregroundStyle(AppTheme.textPrimary)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 20)

            if vm.trkLoading {
                VStack {
                    Spacer()
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Загрузка ТРК…")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textMuted)
                        .padding(.top, 10)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else if let err = vm.trkLoadError, !err.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Не удалось загрузить статус ТРК")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(err)
                        .font(.subheadline)
                        .foregroundStyle(.red.opacity(0.9))
                    Spacer()
                }
                .padding(.horizontal, 20)
            } else {
                if let err = vm.standError, !err.isEmpty {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.red.opacity(0.9))
                        .padding(.horizontal, 20)
                        .padding(.bottom, 10)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(vm.trkColumns) { col in
                            columnRow(col)
                        }

                        if vm.trkColumns.isEmpty {
                            Text("Нет данных по ТРК.")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textMuted)
                                .padding(.top, 8)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(AppTheme.pageBackground.ignoresSafeArea())
    }

    @ViewBuilder
    private func columnRow(_ col: TrkFuellingPointDTO) -> some View {
        let isAvailable = col.status == 0
        let availableL = col.availableLiters.map { floor($0) }
        let statusText: String = {
            switch col.status {
            case 0: return "Ожидание заказа"
            case 1: return "Заблокирована оператором"
            case 2: return "Ошибка/сервис"
            case 3: return "Отпуск топлива"
            case 4: return "Снят пистолет"
            case 5: return "Нет связи/таймаут"
            case 6: return "Связь отключена оператором"
            case 7: return "Ожидание оплаты"
            case 8: return "Используется на другом месте"
            case 9: return "Остановлена"
            case 10: return "Готова к отпуску"
            default: return "Статус \(col.status)"
            }
        }()
        Button {
            guard isAvailable else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            vm.selectTrkColumn(col)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Колонка №\(col.fuellingPointId)")
                        .font(.headline)
                        .foregroundStyle(isAvailable ? AppTheme.textPrimary : AppTheme.textMuted)
                    Text(col.fuelName ?? "Топливо")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textMuted)
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted.opacity(0.95))
                    if isAvailable {
                        if let l = availableL, l > 0 {
                            Text("Доступно для заправки: \(Int(l)) л")
                                .font(.caption)
                                .foregroundStyle(AppTheme.accent.opacity(0.95))
                        } else {
                            Text("Остаток: —")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textMuted)
                        }
                    }
                }
                Spacer()
                Text(isAvailable ? "Свободна" : "Недоступна")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isAvailable ? AppTheme.accent : AppTheme.danger)
                Image(systemName: "chevron.right")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(AppTheme.textMuted.opacity(0.5))
            }
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppTheme.card)
                    .shadow(color: Color.black.opacity(0.05), radius: 8, y: 2)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(AppTheme.stroke, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(!isAvailable)
    }
}
