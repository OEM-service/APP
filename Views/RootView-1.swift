import SwiftUI

// Legacy variant kept for compatibility with pbxproj.
// It is intentionally excluded from compilation to avoid duplicate type definitions.
#if false

struct RootView: View {
    @EnvironmentObject private var vm: FuelingViewModel
    var onOpenMap: () -> Void = {}

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient
                .ignoresSafeArea()

            Group {
                switch vm.phase {
                case .home:
                    HomeView(onOpenMap: onOpenMap)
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
                }
            }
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
        case .pickColumn: return "column"
        case .configure: return "cfg"
        case .pumping: return "pumping"
        case .done: return "done"
        }
    }
}

#endif
