import SwiftUI

// Legacy variant kept for compatibility with pbxproj.
// It is intentionally excluded from compilation to avoid duplicate type definitions.
#if false

/// Главная → Связь → Сервисы → Кошелёк. Собственная нижняя панель с «пилюлей» на выбранной вкладке.
struct MainTabView: View {
    @EnvironmentObject private var fuelingViewModel: FuelingViewModel
    @EnvironmentObject private var session: SessionGate
    @EnvironmentObject private var calls: CallCoordinator

    @State private var tab = 0
    @State private var inboxUnreadTotal = 0

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                switch tab {
                case 0:
                    RootView(onOpenMap: { tab = 2 })
                        .environmentObject(fuelingViewModel)
                case 1:
                    MessengerThreadsView(inboxUnreadTotal: $inboxUnreadTotal)
                        .environmentObject(calls)
                case 2:
                    ServicesHubView(tabSelection: $tab)
                        .environmentObject(fuelingViewModel)
                        .environmentObject(session)
                case 3:
                    WalletHubView()
                        .environmentObject(session)
                default:
                    RootView(onOpenMap: { tab = 2 })
                        .environmentObject(fuelingViewModel)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            IncomingCallBanner()
                .environmentObject(calls)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PillTabBar(selection: $tab, inboxUnread: inboxUnreadTotal)
        }
        .overlay {
            ActiveCallOverlay()
                .environmentObject(calls)
        }
    }
}

#Preview {
    MainTabView()
        .environmentObject(FuelingViewModel())
        .environmentObject(SessionGate())
        .environmentObject(CallCoordinator())
}

#endif
