import SwiftUI

/// Главная → Связь → Сервисы → Кошелёк → Путь; баннер входящего звонка и оверлей LiveKit.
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
                    RootView()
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
                case 4:
                    BoardDiceGameView()
                default:
                    RootView()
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
        .onAppear {
            calls.startPolling()
        }
        .onDisappear {
            calls.stopPolling()
        }
        .task {
            guard !session.needsOnboarding else { return }
            try? await AppBootstrap.resolveAndPersistBackendURL()
        }
    }
}

#Preview {
    MainTabView()
        .environmentObject(FuelingViewModel())
        .environmentObject(SessionGate())
        .environmentObject(CallCoordinator())
}
