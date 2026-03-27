import Foundation
import Combine
import SwiftUI

/// Управляет экраном регистрации и выходом из аккаунта.
@MainActor
final class SessionGate: ObservableObject {
    @Published var needsOnboarding: Bool

    init() {
        needsOnboarding = AssistantSettings.mobileAccessToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func markRegistered() {
        needsOnboarding = false
    }

    func logout() {
        AssistantSettings.clearMobileRegistration()
        AssistantSettings.resetConversation()
        needsOnboarding = true
    }
}
