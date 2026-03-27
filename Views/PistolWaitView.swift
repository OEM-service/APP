import SwiftUI

struct PistolWaitView: View {
    let message: String
    @EnvironmentObject private var vm: FuelingViewModel

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            ProgressView()
                .scaleEffect(1.2)
            Text("Пожалуйста, подождите")
                .font(.title2.bold())
                .foregroundStyle(AppTheme.textPrimary)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            Spacer()

            if let err = vm.standError, !err.isEmpty {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.red.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }
            Spacer().frame(height: 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.pageBackground.ignoresSafeArea())
    }
}

