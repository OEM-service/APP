import CoreImage.CIFilterBuiltins
import SwiftUI

/// Вкладка «Кошелёк»: первые два актива, остальные в «Другие активы»; баланс с саббонусами — в «Информация о бонусе».
struct WalletHubView: View {
    @EnvironmentObject private var session: SessionGate
    @State private var bonWallet: BonWalletInfo?
    @State private var bonWalletError: String?
    @State private var bonWalletLoading = false

    private var allAssets: [WalletAsset] { WalletDemoData.assets }
    private var headAssets: [WalletAsset] { Array(allAssets.prefix(2)) }
    private var tailAssets: [WalletAsset] { Array(allAssets.dropFirst(2)) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    bonChainCard

                    Text("Активы")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)

                    VStack(spacing: 14) {
                        ForEach(headAssets) { asset in
                            WalletAssetRow(asset: asset)
                        }
                    }

                    if !tailAssets.isEmpty {
                        NavigationLink {
                            WalletOtherAssetsView(assets: tailAssets)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(AppTheme.accent.opacity(0.15))
                                        .frame(width: 52, height: 52)
                                    Image(systemName: "square.grid.2x2.fill")
                                        .font(.title2)
                                        .foregroundStyle(AppTheme.accent)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Другие активы")
                                        .font(.headline)
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Text("Ещё \(tailAssets.count) программ")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textMuted)
                                }
                                Spacer()
                                Text("\(tailAssets.count)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(AppTheme.accent)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(AppTheme.accentSoft))
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(AppTheme.textMuted)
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
                        .buttonStyle(.plain)
                    }

                    quickRow

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Аккаунт")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)
                        navRow("Профиль", "person.crop.circle") { ProfileView() }
                        navRow("Помощник AI", "sparkles") { AssistantChatView() }
                        navRow("Сервер и токен", "server.rack") {
                            BackendSettingsView()
                                .environmentObject(session)
                        }
                    }
                    .padding(.top, 8)
                }
                .padding(20)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppTheme.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Кошелёк")
            .navigationBarTitleDisplayMode(.large)
            .task {
                await loadBonWallet()
            }
        }
    }

    private var bonChainCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "circle.hexagongrid.fill")
                    .foregroundStyle(AppTheme.accent)
                Text("BON (блокчейн)")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                if bonWalletLoading {
                    ProgressView()
                        .scaleEffect(0.85)
                }
            }
            if let w = bonWallet {
                Text("Ваш on-chain адрес (bech32, префикс bon):")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)
                Text(w.address)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(AppTheme.textPrimary)
                    .textSelection(.enabled)
                if !w.chainId.isEmpty {
                    Text("chain_id: \(w.chainId) · режим: \(w.mode ?? "—")")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textMuted)
                }
                if let lcd = w.lcdUrl, !lcd.isEmpty {
                    Text("LCD: \(lcd)")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textMuted)
                }
            } else if let err = bonWalletError {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(Color.orange.opacity(0.95))
            } else if !bonWalletLoading {
                Text("Войдите на сервер — подгрузим адрес кошелька.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(AppTheme.stroke, lineWidth: 1)
                )
        )
    }

    @MainActor
    private func loadBonWallet() async {
        guard !session.needsOnboarding else { return }
        bonWalletLoading = true
        bonWalletError = nil
        defer { bonWalletLoading = false }
        do {
            bonWallet = try await MobileBonWalletAPI.fetchMeBonWallet()
        } catch {
            bonWalletError = error.localizedDescription
        }
    }

    private var quickRow: some View {
        HStack(spacing: 0) {
            quickChipStatic("Отправить", "arrow.up.circle.fill")
            NavigationLink {
                WalletReceiveView(prefetchedWallet: bonWallet)
            } label: {
                quickChipLabel("Получить", "arrow.down.circle.fill")
            }
            .buttonStyle(.plain)
            quickChipStatic("Обмен", "arrow.left.arrow.right.circle.fill")
            NavigationLink {
                WalletBonusInfoView()
            } label: {
                quickChipLabel("О бонусе", "info.circle.fill")
            }
            .buttonStyle(.plain)
        }
    }

    private func quickChipLabel(_ title: String, _ icon: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(AppTheme.accent)
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    private func quickChipStatic(_ title: String, _ icon: String) -> some View {
        quickChipLabel(title, icon)
    }

    private func navRow<Destination: View>(_ title: String, _ icon: String, @ViewBuilder dest: () -> Destination) -> some View {
        NavigationLink {
            dest()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(AppTheme.accent)
                    .frame(width: 36)
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textMuted)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppTheme.card)
                    .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(AppTheme.stroke, lineWidth: 1)
                    )
            )
        }
    }
}

struct WalletReceiveView: View {
    @State private var wallet: BonWalletInfo?
    @State private var isLoading = false
    @State private var loadError: String?
    private let prefetchedWallet: BonWalletInfo?
    private let context = CIContext()
    private let filter = CIFilter.qrCodeGenerator()

    init(prefetchedWallet: BonWalletInfo?) {
        self.prefetchedWallet = prefetchedWallet
        _wallet = State(initialValue: prefetchedWallet)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Покажите QR кассиру или отсканируйте на другом устройстве для перевода на ваш BON-кошелёк.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)

                if let w = wallet {
                    qrCard(address: w.address)
                    walletMetaCard(w)
                } else if isLoading {
                    ProgressView("Загружаем адрес кошелька…")
                        .frame(maxWidth: .infinity, alignment: .center)
                } else if let loadError {
                    Text(loadError)
                        .font(.caption)
                        .foregroundStyle(Color.orange.opacity(0.95))
                } else {
                    Text("Адрес пока недоступен. Нажмите «Обновить».")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                }
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Получить")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Обновить") {
                    Task { await loadWallet() }
                }
                .disabled(isLoading)
            }
        }
        .task {
            if wallet == nil {
                await loadWallet()
            }
        }
    }

    private func qrCard(address: String) -> some View {
        VStack(spacing: 14) {
            if let qr = qrImage(for: address) {
                Image(uiImage: qr)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
                    .frame(width: 240, height: 240)
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.white)
                    )
            } else {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 240, height: 240)
                    .overlay {
                        Text("Не удалось сгенерировать QR")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textMuted)
                    }
            }
            Text(address)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(AppTheme.textPrimary)
                .textSelection(.enabled)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            Button("Скопировать адрес") {
                UIPasteboard.general.string = address
            }
            .font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(AppTheme.stroke, lineWidth: 1)
                )
        )
    }

    private func walletMetaCard(_ w: BonWalletInfo) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Детали кошелька")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)
            Text("external_id: \(w.externalId)")
                .font(.caption)
                .foregroundStyle(AppTheme.textMuted)
            Text("chain_id: \(w.chainId) · режим: \(w.mode ?? "—")")
                .font(.caption)
                .foregroundStyle(AppTheme.textMuted)
            if let lcd = w.lcdUrl, !lcd.isEmpty {
                Text("LCD: \(lcd)")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textMuted)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(AppTheme.stroke, lineWidth: 1)
                )
        )
    }

    private func qrImage(for string: String) -> UIImage? {
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let transformed = output.transformed(by: CGAffineTransform(scaleX: 12, y: 12))
        guard let cg = context.createCGImage(transformed, from: transformed.extent) else { return nil }
        return UIImage(cgImage: cg)
    }

    @MainActor
    private func loadWallet() async {
        isLoading = true
        loadError = nil
        defer { isLoading = false }
        do {
            wallet = try await MobileBonWalletAPI.fetchMeBonWallet()
        } catch {
            loadError = error.localizedDescription
        }
    }
}
