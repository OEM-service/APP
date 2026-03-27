import SwiftUI
import UIKit

/// Вкладка «Путь»: небо сверху, дорога с АЗС/магазинами, земля снизу; кубики реагируют на тряску (CoreMotion).
struct BoardDiceGameView: View {
    @StateObject private var vm = BoardDiceGameViewModel()

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let h = geo.size.height
                ZStack {
                    ZStack(alignment: .bottom) {
                        VStack(spacing: 0) {
                            skyBand(height: h * 0.26)
                            boardLayer(size: CGSize(width: geo.size.width, height: h * 0.54))
                                .scaleEffect(vm.boardGroundScale, anchor: .center)
                            groundBand(height: h * 0.20)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        diceOverlay
                            .padding(.bottom, h * 0.22)
                    }

                    VStack {
                        HStack {
                            Spacer()
                            VStack(alignment: .trailing, spacing: 6) {
                                AIGuideOrbView()
                                    .shadow(color: AppTheme.accent.opacity(0.35), radius: 12, y: 4)
                                Text("ИИ-агент")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(AppTheme.textMuted)
                            }
                            .padding(.trailing, 14)
                            .padding(.top, 8)
                        }
                        Spacer()
                    }

                    if vm.showMintBurst, let brand = vm.mintBrand {
                        MintCoinBurstView(brand: brand, amount: 200)
                            .transition(.scale.combined(with: .opacity))
                    }

                    if vm.showBonusToast, let msg = vm.lastBonusMessage {
                        VStack {
                            bonusBanner(text: msg)
                                .padding(.top, 8)
                            Spacer()
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
            }
            .background(AppTheme.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Путь")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Заново") {
                        vm.resetJourney()
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
            .onAppear {
                vm.startMotionUpdates()
                Task { await vm.loadRouteMetricsFromMap() }
            }
            .onDisappear { vm.stopMotionUpdates() }
        }
    }

    private func skyBand(height: CGFloat) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.35, green: 0.55, blue: 0.92),
                    Color(red: 0.12, green: 0.22, blue: 0.48),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            CloudsDecor()
                .opacity(0.35)
        }
        .frame(height: height)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 1)
        }
    }

    private func groundBand(height: CGFloat) -> some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [
                    Color(red: 0.22, green: 0.42, blue: 0.18),
                    Color(red: 0.1, green: 0.18, blue: 0.1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            // «Трава»
            HStack(spacing: 0) {
                ForEach(0..<24, id: \.self) { i in
                    Rectangle()
                        .fill(Color.green.opacity(0.08 + Double(i % 3) * 0.04))
                        .frame(width: 4, height: CGFloat(10 + (i % 5) * 3))
                }
            }
            .offset(y: 4)
        }
        .frame(height: height)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.black.opacity(0.12))
                .frame(height: 1)
        }
    }

    private func boardLayer(size: CGSize) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.18, green: 0.16, blue: 0.14),
                            Color(red: 0.1, green: 0.09, blue: 0.08),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )

            Path { path in
                let pts = vm.pathPoints(in: size)
                guard let first = pts.first else { return }
                path.move(to: first)
                for p in pts.dropFirst() {
                    path.addLine(to: p)
                }
            }
            .stroke(
                LinearGradient(
                    colors: [Color.yellow.opacity(0.85), Color.orange.opacity(0.5)],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round, dash: [2, 10])
            )
            .padding(20)

            ForEach(Array(vm.cells.enumerated()), id: \.element.id) { idx, cell in
                let pts = vm.pathPoints(in: size)
                if idx < pts.count {
                    cellMarker(cell: cell, index: idx)
                        .position(pts[idx])
                }
            }

            pawnView
                .position(vm.pawnPosition(pathPoints: vm.pathPoints(in: size)))
                .animation(.interactiveSpring(response: 0.2, dampingFraction: 0.86), value: vm.microStep)

            routeHud
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(10)

            routeProgressBar
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
        }
        .frame(width: size.width, height: size.height)
        .padding(.horizontal, 12)
    }

    private var routeHud: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "map.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.accent)
                Text("Маршрут")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                if vm.isRouteAnimating {
                    ProgressView()
                        .scaleEffect(0.75)
                        .tint(AppTheme.accent)
                }
            }
            Text(vm.travelStatusLine)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(AppTheme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
            Text(vm.routeMetricsFootnote)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.35))
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.black.opacity(0.42))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(AppTheme.accent.opacity(0.35), lineWidth: 1)
                )
        )
    }

    private var routeProgressBar: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.08))
                    .frame(height: 5)
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.accent, AppTheme.accentSecondary],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(8, g.size.width * CGFloat(vm.routeProgress)), height: 5)
                    .animation(.easeOut(duration: 0.2), value: vm.routeProgress)
            }
        }
        .frame(height: 8)
    }

    @ViewBuilder
    private func cellMarker(cell: BoardCell, index: Int) -> some View {
        switch cell.kind {
        case .start:
            markerCircle(icon: "flag.checkered", colors: [Color.purple.opacity(0.8), Color.blue.opacity(0.6)], label: "Старт")
        case .road:
            Circle()
                .fill(Color.white.opacity(0.06))
                .frame(width: 14, height: 14)
        case .gazpromStation:
            partnerLandmark(assetName: "BrandGazpromneft", fallbackTitle: "ГПН", gradient: [Color.blue, Color.cyan], footnote: "fuelpump.fill")
        case .shop:
            partnerLandmark(assetName: "BrandMagnolia", fallbackTitle: "Магнолия", gradient: [Color.orange, Color.red.opacity(0.85)], footnote: "cart.fill")
        }
    }

    /// Добавьте в Assets изображения `BrandGazpromneft` и `BrandMagnolia` — подставятся вместо заглушки.
    private func partnerLandmark(assetName: String, fallbackTitle: String, gradient: [Color], footnote: String) -> some View {
        VStack(spacing: 2) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 44, height: 40)
                    .shadow(color: .black.opacity(0.4), radius: 5, y: 2)
                if let img = UIImage(named: assetName) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 36, height: 30)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                } else {
                    Text(fallbackTitle)
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .frame(width: 40)
                }
            }
            Image(systemName: footnote)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.55))
        }
    }

    private func markerCircle(icon: String, colors: [Color], label: String) -> some View {
        VStack(spacing: 2) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
                    .frame(width: 38, height: 38)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
            }
            Text(label)
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(AppTheme.textMuted)
        }
    }

    private var pawnView: some View {
        ZStack {
            Circle()
                .strokeBorder(
                    LinearGradient(colors: [AppTheme.accent.opacity(0.9), .white.opacity(0.25)], startPoint: .top, endPoint: .bottom),
                    lineWidth: 2
                )
                .frame(width: 42, height: 42)
                .opacity(vm.isRouteAnimating ? 0.95 : 0.55)
            Circle()
                .fill(
                    RadialGradient(colors: [AppTheme.accent, AppTheme.accent.opacity(0.4)], center: .center, startRadius: 2, endRadius: 22)
                )
                .frame(width: 36, height: 36)
                .shadow(color: AppTheme.accent.opacity(0.45), radius: 8, y: 2)
            Image(systemName: "car.fill")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
        }
        .scaleEffect(vm.isRouteAnimating ? 1.1 : 1)
        .animation(
            vm.isRouteAnimating
                ? .easeInOut(duration: 0.42).repeatForever(autoreverses: true)
                : .default,
            value: vm.isRouteAnimating
        )
    }

    private var diceShakeNorm: CGFloat {
        min(1, vm.diceFlight / 56)
    }

    private var diceOverlay: some View {
        VStack(spacing: 8) {
            if vm.motionUnavailableUseButton {
                Button {
                    vm.triggerManualShakeAndRoll()
                } label: {
                    Label("Тряхнуть (симулятор)", systemImage: "iphone.radiowaves.left.and.right")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(AppTheme.card).overlay(Capsule().stroke(AppTheme.stroke)))
                }
                .foregroundStyle(AppTheme.accent)
                .disabled(vm.isRouteAnimating)
                .opacity(vm.isRouteAnimating ? 0.45 : 1)
            } else {
                Text(
                    vm.isRouteAnimating
                        ? "Дождитесь, пока фишка пройдёт участок (шаги по 100 м)…"
                        : (vm.isShakingDevice ? "Трясите iPhone…" : "Потрясите iPhone, чтобы бросить кубики (3D)")
                )
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textMuted)
                    .multilineTextAlignment(.center)
            }

            SceneKitDicePairView(
                isRolling: vm.isShakingDevice,
                shakeAmount: diceShakeNorm,
                faceA: vm.diceA,
                faceB: vm.diceB
            )
            .frame(height: 168)
            .frame(maxWidth: 340)

            Text("Баллы на сервере: ГПН \(vm.lastCreditGPN) · Магнолия \(vm.lastCreditMag)")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.textMuted)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 10)
    }

    private func bonusBanner(text: String) -> some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.black.opacity(0.55))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(AppTheme.accent.opacity(0.5)))
            )
            .padding(.horizontal, 16)
    }
}

private struct CloudsDecor: View {
    var body: some View {
        GeometryReader { g in
            ForEach(0..<5, id: \.self) { i in
                Ellipse()
                    .fill(Color.white.opacity(0.55))
                    .frame(width: CGFloat(60 + i * 18), height: CGFloat(22 + i * 4))
                    .offset(x: CGFloat(i) * g.size.width * 0.22 - 20, y: CGFloat(i) * 14 + 8)
            }
        }
    }
}

#Preview {
    BoardDiceGameView()
}
