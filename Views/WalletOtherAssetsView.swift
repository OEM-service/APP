import SwiftUI

/// Остальные активы после первых двух на главном экране кошелька.
struct WalletOtherAssetsView: View {
    let assets: [WalletAsset]

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                ForEach(assets) { asset in
                    WalletAssetRow(asset: asset)
                }
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Другие активы")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct WalletAssetRow: View {
    let asset: WalletAsset

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.accentSoft)
                    .frame(width: 52, height: 52)
                Image(systemName: asset.symbolName)
                    .font(.title2)
                    .foregroundStyle(AppTheme.accent)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(asset.title)
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                if let sub = asset.subtitle, !sub.isEmpty {
                    Text(sub)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                }
            }
            Spacer(minLength: 8)
            Text(asset.balanceDisplay)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.accent)
                .multilineTextAlignment(.trailing)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.card)
                .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(AppTheme.stroke, lineWidth: 1)
                )
        )
    }
}
