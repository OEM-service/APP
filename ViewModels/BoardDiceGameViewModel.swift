import Combine
import CoreGraphics
import CoreMotion
import SwiftUI
import UIKit

enum BoardCellKind: Equatable {
    case start
    case road
    case gazpromStation
    case shop
}

struct BoardCell: Identifiable {
    let id: Int
    let kind: BoardCellKind
}

/// Игровая логика «Путь»: **1 шаг фишки = 100 м** условной карты; длинные перегоны (напр. Магнолия → ГПН 2 км) требуют **нескольких бросков**, фишка замирает **между** точками.
@MainActor
final class BoardDiceGameViewModel: ObservableObject {
    @Published private(set) var cells: [BoardCell] = []
    /// Текущая позиция в микро-шагах (каждый = 100 м) от старта вдоль всей змейки.
    @Published private(set) var microStep: Int = 0
    @Published private(set) var diceA: Int = 1
    @Published private(set) var diceB: Int = 1
    @Published private(set) var isShakingDevice = false
    @Published private(set) var diceFlight: CGFloat = 0
    @Published private(set) var diceSpin: Double = 0
    @Published private(set) var boardGroundScale: CGFloat = 1
    @Published private(set) var isRouteAnimating = false
    /// Подпись под полем: где фишка, сколько шагов до узла.
    @Published private(set) var travelStatusLine: String = ""
    /// Подсказка под HUD: демо или реальные сегменты с карты.
    @Published private(set) var routeMetricsFootnote: String =
        "1 шаг фишки = 100 м · Длины рёбер подгружаются с карты (bbox), иначе остаётся демо-маршрут."
    @Published var motionUnavailableUseButton = false
    @Published var lastBonusMessage: String?
    @Published var showBonusToast = false
    @Published var showMintBurst = false
    @Published var mintBrand: GameMintBrand?
    @Published var lastCreditGPN = 0
    @Published var lastCreditMag = 0

    private var edgeSteps: [Int] = BoardRouteConfig.edgeSteps
    private var edgeHints: [String] = BoardRouteConfig.edgeHints
    private(set) var cumulativeToNode: [Int] = []

    private let motion = CMMotionManager()
    private var shakeTimer: Timer?
    private var settleTask: Task<Void, Never>?
    private var jitterT: CGFloat = 0

    private let shakeThreshold: Double = 0.32
    private let settleDelayNs: UInt64 = 380_000_000
    /// Пауза между микро-шагами (видно «идёт 100 м»).
    private let microStepDelayNs: UInt64 = 82_000_000

    var totalMicroSteps: Int { edgeSteps.reduce(0, +) }

    var routeProgress: Double {
        guard totalMicroSteps > 0 else { return 0 }
        return min(1, Double(microStep) / Double(totalMicroSteps))
    }

    init() {
        buildBoard()
        recomputeCumulativeFromEdges()
        refreshTravelLine()
    }

    /// Загружает POI из того же bbox, что карта по умолчанию; при успехе рёбра = геодезические расстояния между 16 точками.
    func loadRouteMetricsFromMap() async {
        let b = BoardRouteFromMap.defaultBBox()
        do {
            let items = try await MapAPIService.fetchPOIsInRegion(
                minLat: b.minLat,
                maxLat: b.maxLat,
                minLng: b.minLng,
                maxLng: b.maxLng,
                kinds: "azs,shop",
                limit: 800
            )
            guard let w = BoardRouteFromMap.pickWaypoints(from: items),
                  let built = BoardRouteFromMap.edgeStepsAndHints(from: w)
            else {
                await MainActor.run {
                    routeMetricsFootnote =
                        "В выбранном прямоугольнике карты меньше 16 точек (azs+shop) — демо-длины рёбер."
                }
                return
            }
            await MainActor.run {
                applyMapRoute(steps: built.steps, hints: built.hints)
            }
        } catch {
            await MainActor.run {
                let msg = String(error.localizedDescription.prefix(72))
                routeMetricsFootnote = "Карта: \(msg) — демо-маршрут."
            }
        }
    }

    private func recomputeCumulativeFromEdges() {
        var c: [Int] = [0]
        for e in edgeSteps {
            c.append(c.last! + e)
        }
        cumulativeToNode = c
    }

    private func applyMapRoute(steps: [Int], hints: [String]) {
        objectWillChange.send()
        edgeSteps = steps
        edgeHints = hints
        recomputeCumulativeFromEdges()
        microStep = min(microStep, totalMicroSteps)
        routeMetricsFootnote =
            "1 шаг = 100 м · Рёбра по 16 точкам с карты (API bbox, azs+shop), расстояние по дуге Земли."
        refreshTravelLine()
    }

    private func buildBoard() {
        let kinds: [BoardCellKind] = [
            .start,
            .road, .road, .gazpromStation,
            .road, .shop, .road, .road,
            .gazpromStation, .road, .shop, .road,
            .road, .road, .gazpromStation, .road,
        ]
        cells = kinds.enumerated().map { BoardCell(id: $0.offset, kind: $0.element) }
        assert(cells.count - 1 == edgeSteps.count)
    }

    var lastCellIndex: Int { max(cells.count - 1, 0) }

    func pathPoints(in size: CGSize) -> [CGPoint] {
        let w = size.width
        let h = size.height
        let margin = CGSize(width: 32, height: 28)
        let rows = 4
        let cols = 4
        var pts: [CGPoint] = []
        for row in 0..<rows {
            let fy = margin.height + CGFloat(row) / CGFloat(max(rows - 1, 1)) * (h - margin.height * 2)
            let leftToRight = row % 2 == 0
            for c in 0..<cols {
                let col = leftToRight ? c : (cols - 1 - c)
                let fx = margin.width + CGFloat(col) / CGFloat(max(cols - 1, 1)) * (w - margin.width * 2)
                pts.append(CGPoint(x: fx, y: fy))
            }
        }
        return pts.prefix(cells.count).map { $0 }
    }

    /// Позиция фишки с **интерполяцией** вдоль ребра (промежуточные «100 м»).
    func pawnPosition(pathPoints: [CGPoint]) -> CGPoint {
        guard let first = pathPoints.first else { return .zero }
        guard pathPoints.count >= 2, !edgeSteps.isEmpty else { return first }
        let cum = cumulativeToNode
        let s = min(max(0, microStep), totalMicroSteps)
        if s >= (cum.last ?? 0) { return pathPoints.last ?? first }

        for i in 0..<edgeSteps.count {
            let from = cum[i]
            let to = cum[i + 1]
            guard s >= from && s <= to else { continue }
            let len = max(1, edgeSteps[i])
            let offset = s - from
            if offset == 0 { return pathPoints[i] }
            let t = min(1, max(0, Double(offset) / Double(len)))
            let a = pathPoints[i]
            let b = pathPoints[i + 1]
            return CGPoint(
                x: a.x + (b.x - a.x) * CGFloat(t),
                y: a.y + (b.y - a.y) * CGFloat(t)
            )
        }
        return pathPoints.last ?? first
    }

    func startMotionUpdates() {
        settleTask?.cancel()
        if motion.isDeviceMotionAvailable {
            motionUnavailableUseButton = false
            motion.deviceMotionUpdateInterval = 1 / 50
            motion.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: .main) { [weak self] data, _ in
                guard let self else { return }
                let ua = data?.userAcceleration ?? CMAcceleration(x: 0, y: 0, z: 0)
                let m = sqrt(ua.x * ua.x + ua.y * ua.y + ua.z * ua.z)
                Task { @MainActor in
                    self.handleMotionMag(m)
                }
            }
        } else {
            motionUnavailableUseButton = true
        }
    }

    func stopMotionUpdates() {
        motion.stopDeviceMotionUpdates()
        shakeTimer?.invalidate()
        shakeTimer = nil
        settleTask?.cancel()
        isShakingDevice = false
        diceFlight = 0
    }

    private func handleMotionMag(_ m: Double) {
        guard !isRouteAnimating else { return }
        if m > shakeThreshold {
            settleTask?.cancel()
            if !isShakingDevice {
                isShakingDevice = true
                startShakeAnimationLoop()
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
            boardGroundScale = 0.88 + CGFloat(min(m / 2.2, 1)) * 0.08
        } else {
            settleTask?.cancel()
            settleTask = Task {
                try? await Task.sleep(nanoseconds: settleDelayNs)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    self.finishShakeAndRoll()
                }
            }
        }
    }

    func triggerManualShakeAndRoll() {
        guard !isShakingDevice, !isRouteAnimating else { return }
        isShakingDevice = true
        startShakeAnimationLoop()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 700_000_000)
            self.finishShakeAndRoll()
        }
    }

    private func startShakeAnimationLoop() {
        shakeTimer?.invalidate()
        shakeTimer = Timer.scheduledTimer(withTimeInterval: 1 / 45, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let s = self, s.isShakingDevice else { return }
                s.jitterT += 0.42
                s.diceFlight = abs(sin(Double(s.jitterT))) * 56 + CGFloat.random(in: 0...10)
                s.diceSpin += 0.31
            }
        }
        RunLoop.main.add(shakeTimer!, forMode: .common)
    }

    private func finishShakeAndRoll() {
        guard isShakingDevice, !isRouteAnimating else { return }
        isShakingDevice = false
        shakeTimer?.invalidate()
        shakeTimer = nil

        diceA = Int.random(in: 1...6)
        diceB = Int.random(in: 1...6)

        withAnimation(.spring(response: 0.5, dampingFraction: 0.72)) {
            diceFlight = 0
            boardGroundScale = 1.0
        }

        UINotificationFeedbackGenerator().notificationOccurred(.success)

        let steps = diceA + diceB
        movePlayerMicroSteps(steps)
    }

    private func movePlayerMicroSteps(_ delta: Int) {
        guard delta > 0 else { return }
        let target = min(microStep + delta, totalMicroSteps)
        guard target > microStep else { return }

        isRouteAnimating = true
        Task {
            var pos = microStep
            while pos < target {
                try? await Task.sleep(nanoseconds: microStepDelayNs)
                pos += 1
                await MainActor.run {
                    self.microStep = pos
                    self.refreshTravelLine()
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                }
            }
            await MainActor.run {
                self.isRouteAnimating = false
                self.evaluateLandingOnNode()
            }
        }
    }

    private func evaluateLandingOnNode() {
        guard let idx = cumulativeToNode.firstIndex(of: microStep) else { return }
        guard idx < cells.count else { return }
        switch cells[idx].kind {
        case .gazpromStation:
            Task { @MainActor in
                await creditPartnerLanding(partner: "gazpromneft", mint: .gazpromneft, message: "Газпромнефть: начисление бонусов программы лояльности.")
            }
        case .shop:
            Task { @MainActor in
                await creditPartnerLanding(partner: "magnolia", mint: .magnolia, message: "Магнолия: бонусы магазина у трассы.")
            }
        case .start:
            presentBonusBannerOnly("Старт: удачной дороги!")
        case .road:
            break
        }
    }

    private func presentBonusBannerOnly(_ text: String) {
        lastBonusMessage = text
        showBonusToast = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        Task {
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            await MainActor.run {
                withAnimation { self.showBonusToast = false }
            }
        }
    }

    private func creditPartnerLanding(partner: String, mint: GameMintBrand, message: String) async {
        showMintBurst = true
        mintBrand = mint
        lastBonusMessage = message
        showBonusToast = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        do {
            let r = try await MobileGameRewardAPI.creditPartner(partner: partner, amount: 200)
            lastCreditGPN = r.gamePartnerGazpromneftPoints
            lastCreditMag = r.gamePartnerMagnoliaPoints
            lastBonusMessage = "\(message)\n+200 на счёт. Газпромнефть: \(lastCreditGPN) · Магнолия: \(lastCreditMag)"
        } catch {
            lastBonusMessage = "\(message)\nСервер: \(error.localizedDescription)"
        }

        try? await Task.sleep(nanoseconds: 2_700_000_000)
        withAnimation(.easeOut(duration: 0.4)) {
            showMintBurst = false
            mintBrand = nil
        }
        try? await Task.sleep(nanoseconds: 550_000_000)
        withAnimation { showBonusToast = false }
    }

    private func refreshTravelLine() {
        let cum = cumulativeToNode
        if microStep >= totalMicroSteps {
            travelStatusLine = "Финиш трека · «Заново», чтобы круг замкнуть."
            return
        }
        if let idx = cum.firstIndex(of: microStep) {
            travelStatusLine = nodeCaption(at: idx)
            return
        }
        for i in 0..<edgeSteps.count {
            let a = cum[i]
            let b = cum[i + 1]
            if microStep > a && microStep < b {
                let done = microStep - a
                let total = edgeSteps[i]
                let left = total - done
                let metersLeft = left * Int(BoardRouteMetrics.metersPerStep)
                let hint = edgeHints[i]
                travelStatusLine =
                    "В пути · \(hint). Ещё \(left) шагов (~\(metersLeft) м) до следующей точки."
                return
            }
        }
        travelStatusLine = "1 шаг кубиков = 100 м на «карте» между пинами."
    }

    private func nodeCaption(at i: Int) -> String {
        guard i < cells.count else { return "" }
        switch cells[i].kind {
        case .start:
            return "Старт · каждый шаг фишки — 100 м условной карты."
        case .road:
            return "Отметка на трассе · продолжайте бросать кубики."
        case .gazpromStation:
            return "Точка «Газпромнефть» на маршруте (полное попадание)."
        case .shop:
            return "Точка «Магнолия» (полное попадание). Длина следующего перегона зависит от подгруженного маршрута."
        }
    }

    func resetJourney() {
        settleTask?.cancel()
        shakeTimer?.invalidate()
        shakeTimer = nil
        isShakingDevice = false
        diceFlight = 0
        diceSpin = 0
        boardGroundScale = 1
        microStep = 0
        isRouteAnimating = false
        diceA = 1
        diceB = 1
        showBonusToast = false
        lastBonusMessage = nil
        showMintBurst = false
        mintBrand = nil
        refreshTravelLine()
    }
}
