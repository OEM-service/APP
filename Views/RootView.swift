import SwiftUI

struct RootView: View {
    @EnvironmentObject private var vm: FuelingViewModel

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient
                .ignoresSafeArea()

            Group {
                switch vm.phase {
                case .home:
                    HomeView()
                case .pickStation:
                    StationPickerView()
                case .pickColumn:
                    ColumnPickerView()
                case .configure:
                    ConfigureView()
                case .pumping:
                    PumpingView()
                case .done(let total, let liters):
                    DoneView(totalRub: total, liters: liters)
                case .pistolWait(let message):
                    PistolWaitView(message: message)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            ))
            .animation(.spring(response: 0.45, dampingFraction: 0.88), value: phaseKey)
        }
    }

    private var phaseKey: String {
        switch vm.phase {
        case .home: return "home"
        case .pickStation: return "pick"
        case .pickColumn: return "col"
        case .configure: return "cfg"
        case .pumping: return "pumping"
        case .done: return "done"
        case .pistolWait: return "pistol"
        }
    }
}
