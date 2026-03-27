import SwiftUI

@main
struct OnlineFuelingApp: App {
    @StateObject private var fuelingViewModel = FuelingViewModel()
    @StateObject private var session = SessionGate()
    @StateObject private var calls = CallCoordinator()

    var body: some Scene {
        WindowGroup {
            Group {
                if session.needsOnboarding {
                    OnboardingView()
                        .environmentObject(session)
                } else {
                    MainTabView()
                        .environmentObject(fuelingViewModel)
                        .environmentObject(session)
                        .environmentObject(calls)
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}
