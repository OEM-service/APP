import SwiftUI
import UIKit

// Legacy variant kept for compatibility with pbxproj.
// It is intentionally excluded from compilation to avoid duplicate type definitions.
#if false

struct StationPickerView: View {
    @EnvironmentObject private var vm: FuelingViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Button {
                    vm.goHome()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(AppTheme.accent)
                }
                Text("АЗС рядом")
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 8)

            Text("Выберите станцию — покажем цены и дальнейшие шаги.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textMuted)
                .padding(.horizontal, 20)
                .padding(.bottom, 16)

            ScrollView {
                LazyVStack(spacing: 14) {
                    ForEach(vm.stations) { station in
                        StationRowCard(station: station) {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            vm.selectStation(station)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
        }
    }
}

private struct StationRowCard: View {
    let station: Station
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.accent.opacity(0.2))
                        .frame(width: 52, height: 52)
                    Image(systemName: "fuelpump.fill")
                        .font(.title2)
                        .foregroundStyle(AppTheme.accent)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(station.name)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(station.address)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textMuted)
                    HStack(spacing: 12) {
                        Label(String(format: "%.1f км", station.distanceKm), systemImage: "location.fill")
                        if station.isOpen24h {
                            Label("круглосуточно", systemImage: "moon.stars.fill")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted.opacity(0.9))
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(AppTheme.textMuted)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(AppTheme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(AppTheme.stroke, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(ScaleOnPressButtonStyle())
    }
}

private struct ScaleOnPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

#endif
