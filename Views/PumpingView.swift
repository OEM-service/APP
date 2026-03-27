import SwiftUI

struct PumpingView: View {
    @EnvironmentObject private var vm: FuelingViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                PumpingRing(progress: vm.pumpProgress, pulse: vm.pumpPulse)
                    .padding(.top, 16)

                VStack(spacing: 8) {
                    Text("Идёт заправка")
                        .font(.title2.bold())
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("\(Int(vm.pumpProgress * 100))% · \(String(format: "%.0f", vm.liters)) л · \(vm.fuelType.rawValue)")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textMuted)
                }

                if vm.standAPIEnabled {
                    FuelingStandStatusCard(
                        session: vm.standSession,
                        modeSubtitle: vm.standModeSubtitle,
                        flowNote: vm.standFlowNote
                    )
                    .padding(.horizontal, 8)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
