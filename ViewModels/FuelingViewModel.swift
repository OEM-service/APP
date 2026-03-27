import Combine
import Foundation
import SwiftUI
import UIKit

@MainActor
final class FuelingViewModel: ObservableObject {
    @Published var phase: FuelingPhase = .home
    @Published var selectedStation: Station?
    @Published var fuelType: FuelType = .ai95
    @Published var liters: Double = 25
    @Published var stations: [Station] = Station.mock
    /// Для анимации кольца
    @Published var pumpProgress: Double = 0
    @Published var pumpPulse: Bool = false

    /// Последний снимок сессии стенда (mobile `/fueling/...`).
    @Published var standSession: FuelingSessionDTO?
    @Published var standError: String?
    /// Нефатальное пояснение (например sync-actual недоступен — идём на плановые литры).
    @Published var standFlowNote: String?
    /// Параметры для SERVIO (если отличаются от дефолта стенда).
    @Published var standAzsNumber: Int = 1
    @Published var standFuellingPointId: Int = 1

    // ТРК: нормализованный статус колонок под iOS.
    @Published var trkColumns: [TrkFuellingPointDTO] = []
    @Published var trkLoading: Bool = false
    @Published var trkLoadError: String?
    @Published var selectedTrkColumn: TrkFuellingPointDTO?

    private var pumpTask: Task<Void, Never>?
    private var trkLoadTask: Task<Void, Never>?

    var maxSelectableLiters: Double {
        let raw = selectedTrkColumn?.availableLiters
        guard let raw, raw > 0 else { return 0 }
        return floor(raw)
    }

    var effectiveMinLiters: Double { 1 }

    private func priceDecimal(from double: Double) -> Decimal {
        // Чтобы избежать "0.30000000004" — округляем до 2 знаков.
        let s = String(format: "%.2f", double)
        return Decimal(string: s) ?? Decimal(double)
    }

    /// Есть mobile token — ходим в реальный API заправки.
    var standAPIEnabled: Bool {
        !AssistantSettings.mobileAccessToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var pricePerLiter: Decimal {
        if let p = selectedTrkColumn?.price {
            return priceDecimal(from: p)
        }
        guard let s = selectedStation else { return 0 }
        return fuelType.pricePerLiter(at: s)
    }

    var estimatedTotal: Decimal {
        guard selectedStation != nil else { return 0 }
        return pricePerLiter * Decimal(liters)
    }

    var standModeSubtitle: String {
        standAPIEnabled
            ? "Режим API: сессия и flowStep с бэкенда."
            : "Демо без API: подключите сервер и зарегистрируйте устройство."
    }

    func selectStation(_ station: Station) {
        selectedStation = station
        if let n = station.azsNumber, n > 0 {
            standAzsNumber = n
        }
        pumpTask?.cancel()
        pumpTask = nil
        pumpPulse = false
        pumpProgress = 0
        standSession = nil
        standError = nil
        standFlowNote = nil

        trkColumns = []
        trkLoading = false
        trkLoadError = nil
        selectedTrkColumn = nil

        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
            phase = .pickColumn
        }

        trkLoadTask?.cancel()
        trkLoadTask = Task { await self.loadTrkStatusFullRange() }
    }

    func goPickStation() {
        trkLoadTask?.cancel()
        trkColumns = []
        selectedTrkColumn = nil
        trkLoadError = nil
        standSession = nil
        standError = nil
        standFlowNote = nil

        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
            phase = .pickStation
        }
    }

    func goPickColumn() {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
            phase = .pickColumn
        }
    }

    func goHome() {
        pumpTask?.cancel()
        pumpTask = nil
        trkLoadTask?.cancel()
        trkLoadTask = nil
        pumpProgress = 0
        pumpPulse = false
        selectedStation = nil
        trkColumns = []
        selectedTrkColumn = nil
        trkLoadError = nil
        trkLoading = false
        standSession = nil
        standError = nil
        standFlowNote = nil
        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
            phase = .home
        }
    }

    func startPumping() {
        pumpTask?.cancel()
        pumpProgress = 0
        pumpPulse = false
        standError = nil
        standFlowNote = nil

        if standAPIEnabled {
            pumpTask = Task { await runStandFuelingFlow() }
        } else {
            pumpTask = Task { await runDemoPumpingAnimation() }
        }
    }

    private func runDemoPumpingAnimation() async {
        let steps = 60
        for i in 0...steps {
            try? await Task.sleep(nanoseconds: 50_000_000)
            if Task.isCancelled { return }
            let p = Double(i) / Double(steps)
            await MainActor.run {
                pumpProgress = p
                phase = .pumping(progress: p)
            }
        }
        await MainActor.run {
            pumpPulse = false
            let total = estimatedTotal
            withAnimation(.spring(response: 0.55, dampingFraction: 0.75)) {
                phase = .done(totalRub: total, liters: liters)
            }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }

    private func runStandFuelingFlow() async {
        guard selectedStation != nil else {
            await MainActor.run {
                standError = "Станция не выбрана."
                pumpPulse = false
                phase = .pickStation
            }
            return
        }
        guard let selected = selectedTrkColumn else {
            await MainActor.run {
                standError = "Колонка не выбрана или ТРК не загружена."
                pumpPulse = false
                phase = .pickColumn
            }
            return
        }

        let azs = standAzsNumber
        let fp = selected.fuellingPointId
        let fallbackAmount = NSDecimalNumber(decimal: estimatedTotal).doubleValue

        do {
            // 1) Перед оплатой (run-prepay) проверяем, что колонка действительно свободна.
            let okStart = try await ensureColumnFreeBeforePaymentOrWait(fpId: fp, azsNumber: azs)
            guard okStart else { return }

            await MainActor.run {
                pumpPulse = true
                pumpProgress = 0
                withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                    phase = .pumping(progress: 0)
                }
            }

            // Важно: литералы/топливо берём из ТРК (справочник товаров + остаток).
            let litersLocal = liters
            let fuelItem = selectedTrkColumn?.item ?? fuelType.standFuelItemCode
            let fuelName = selectedTrkColumn?.fuelName ?? "FUEL \(fuelItem)"

            let createBody = MobileFuelingCreateSessionBody(
                azsNumber: azs,
                fuellingPointId: fp,
                fuelItem: fuelItem,
                fuelName: fuelName,
                presetMode: 0,
                presetQuantity: litersLocal,
                presetAmount: 0
            )
            let created = try await MobileFuelingAPI.createSession(createBody)
            let initial = try await MobileFuelingAPI.getSession(sessionId: created.sessionId)
            await MainActor.run { standSession = initial }

            // 2) Прямо перед оплатой ещё раз опрашиваем ТРК (учитываем гонки).
            let okPrepay = try await ensureColumnFreeBeforePaymentOrWait(fpId: fp, azsNumber: azs)
            guard okPrepay else { return }

            if litersLocal > liters {
                await MainActor.run {
                    pumpPulse = false
                    standError = "Остаток по ТРК уменьшился. Выберите объём заново."
                    phase = .pickColumn
                }
                return
            }

            let prepay = try await MobileFuelingAPI.flowRunPrepay(sessionId: created.sessionId)
            await MainActor.run { standSession = prepay }

            let steps = 60
            for i in 0...steps {
                try? await Task.sleep(nanoseconds: 50_000_000)
                if Task.isCancelled { return }
                let p = Double(i) / Double(steps)
                if i % 10 == 0, i > 0 {
                    if let polled = try? await MobileFuelingAPI.getSession(sessionId: created.sessionId) {
                        await MainActor.run { standSession = polled }
                    }
                }
                await MainActor.run {
                    pumpProgress = p
                    phase = .pumping(progress: p)
                }
            }

            let ended = try await MobileFuelingAPI.flowEnd(sessionId: created.sessionId)
            await MainActor.run { standSession = ended }

            let priceCol = ended.columnPrice ?? prepay.columnPrice ?? 0

            var actualQty = litersLocal
            var amountFromPump: Double?
            await MainActor.run { standFlowNote = nil }
            do {
                let synced = try await MobileFuelingAPI.flowSyncActual(sessionId: created.sessionId)
                await MainActor.run { standSession = synced }
                if let q = synced.actualQuantity, q > 0 {
                    actualQty = q
                    if let aa = synced.actualAmount, aa > 0 {
                        amountFromPump = aa
                    }
                    await MainActor.run {
                        standFlowNote = String(format: "Факт с ТРК: %.2f л", q)
                    }
                } else {
                    await MainActor.run {
                        standFlowNote = "ТРК не отдал факт — для коррекции используем плановые литры."
                    }
                }
            } catch {
                await MainActor.run {
                    standFlowNote = "Sync-actual: \(error.localizedDescription). Используем плановые литры."
                }
            }

            let actualAmt: Double
            if let aa = amountFromPump, aa > 0 {
                actualAmt = aa
            } else if priceCol > 0 {
                actualAmt = (priceCol * actualQty * 100).rounded() / 100
            } else {
                let ratio = litersLocal > 0 ? (actualQty / litersLocal) : 1
                actualAmt = (fallbackAmount * ratio * 100).rounded() / 100
            }

            let corrected = try await MobileFuelingAPI.flowCorrection(
                sessionId: created.sessionId,
                actualQuantity: actualQty,
                actualAmount: actualAmt
            )
            await MainActor.run { standSession = corrected }

            let rawAmt = (corrected.actualAmount ?? 0) > 0 ? (corrected.actualAmount ?? actualAmt) : actualAmt
            let totalRub = Decimal(string: String(format: "%.2f", rawAmt)) ?? Decimal(rawAmt)

            await MainActor.run {
                pumpPulse = false
                withAnimation(.spring(response: 0.55, dampingFraction: 0.75)) {
                    phase = .done(totalRub: totalRub, liters: actualQty)
                }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
        } catch {
            await MainActor.run {
                pumpPulse = false
                standError = error.localizedDescription
                phase = .pickColumn
            }
        }
    }

    func selectTrkColumn(_ col: TrkFuellingPointDTO) {
        selectedTrkColumn = col
        standFuellingPointId = col.fuellingPointId
        standError = nil

        // Если код товара совпадает с нашим справочником FuelType, синхронизируем fuelType,
        // чтобы fallback-цена (если в ТРК не пришла) была корректной.
        if let item = col.item {
            if item == FuelType.ai95.standFuelItemCode { fuelType = .ai95 }
            if item == FuelType.ai98.standFuelItemCode { fuelType = .ai98 }
            if item == FuelType.diesel.standFuelItemCode { fuelType = .diesel }
        }

        // Если к колонке привязан лимит — ограничиваем выбранный объём.
        let maxL = maxSelectableLiters
        if maxL > 0 {
            if liters > maxL { liters = maxL }
            if liters < effectiveMinLiters { liters = effectiveMinLiters }
        }

        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
            phase = .configure
        }
    }

    private func loadTrkDemoColumns() {
        // Демо-данные на случай, когда токен мобильного доступа отсутствует.
        // Освободим "колонки" со статусом 0.
        var out: [TrkFuellingPointDTO] = []
        let baseItem = fuelType.standFuelItemCode
        let baseName = "FUEL \(baseItem)"
        for c in FuelColumn.demoSet {
            out.append(
                TrkFuellingPointDTO(
                    fuellingPointId: c.id,
                    status: c.isOccupied ? 1 : 0,
                    item: c.isOccupied ? nil : baseItem,
                    fuelName: c.isOccupied ? nil : baseName,
                    price: nil,
                    availableLiters: c.isOccupied ? nil : 70
                )
            )
        }
        trkColumns = out.sorted { $0.fuellingPointId < $1.fuellingPointId }
        trkLoading = false
        trkLoadError = nil
        trkLoadError = nil

        let free = trkColumns.filter { $0.status == 0 }.sorted { $0.fuellingPointId < $1.fuellingPointId }.first
        selectedTrkColumn = free
        if let free {
            standFuellingPointId = free.fuellingPointId
            // clamping based on demo max
            let maxL = maxSelectableLiters
            if maxL > 0 {
                if liters > maxL { liters = maxL }
                if liters < effectiveMinLiters { liters = effectiveMinLiters }
            }
        }
    }

    private func loadTrkStatusFullRange() async {
        guard selectedStation != nil else { return }

        trkLoading = true
        trkLoadError = nil
        defer { trkLoading = false }

        do {
            if !standAPIEnabled {
                await MainActor.run {
                    loadTrkDemoColumns()
                }
                return
            }

            let res = try await MobileFuelingAPI.getTrkStatus(azsNumber: standAzsNumber, from: 1, to: 18)
            let sorted = res.fuellingPoints.sorted { $0.fuellingPointId < $1.fuellingPointId }

            await MainActor.run {
                trkColumns = sorted
                trkLoadError = nil

                // Оставляем выделение, только если колонка свободна.
                if let cur = selectedTrkColumn,
                   let refreshed = trkColumns.first(where: { $0.fuellingPointId == cur.fuellingPointId }),
                   refreshed.status == 0 {
                    selectedTrkColumn = refreshed
                } else {
                    selectedTrkColumn = trkColumns.filter { $0.status == 0 }.first
                }

                if let sel = selectedTrkColumn {
                    standFuellingPointId = sel.fuellingPointId
                    let maxL = maxSelectableLiters
                    if maxL > 0 {
                        if liters > maxL { liters = maxL }
                        if liters < effectiveMinLiters { liters = effectiveMinLiters }
                    }
                }
            }
        } catch {
            await MainActor.run {
                trkLoadError = error.localizedDescription
                trkColumns = []
                selectedTrkColumn = nil
            }
        }
    }

    private func upsertTrkPoint(_ p: TrkFuellingPointDTO) {
        if let idx = trkColumns.firstIndex(where: { $0.fuellingPointId == p.fuellingPointId }) {
            trkColumns[idx] = p
        } else {
            trkColumns.append(p)
        }
        selectedTrkColumn = p
        standFuellingPointId = p.fuellingPointId
    }

    private func clampLitersToAvailable(from p: TrkFuellingPointDTO) {
        guard let maxRaw = p.availableLiters, maxRaw > 0 else { return }
        let maxL = floor(maxRaw)
        if maxL <= 0 { return }
        if liters > maxL { liters = maxL }
        if liters < effectiveMinLiters { liters = effectiveMinLiters }
    }

    /// Проверка перед оплатой: колонка должна быть свободна (`status==0`).
    /// Если пистолет не снят — ждём `status==7`, после чего попытка завершается.
    private func ensureColumnFreeBeforePaymentOrWait(fpId: Int, azsNumber: Int) async throws -> Bool {
        let wasPumpingUI = {
            if case .pumping = phase { return true }
            return false
        }()

        let fetch = {
            try await MobileFuelingAPI.getTrkStatus(azsNumber: azsNumber, from: fpId, to: fpId)
        }
        let firstRes = try await fetch()
        guard let point = firstRes.fuellingPoints.first else {
            throw NSError(domain: "trk", code: 1, userInfo: [NSLocalizedDescriptionKey: "ТРК: колонка не найдена в ответе."])
        }

        await MainActor.run {
            upsertTrkPoint(point)
            clampLitersToAvailable(from: point)
        }

        // По вашей таблице:
        // 0 — просто/ожидание заказа (пистолет не снят)
        // 4 — снят пистолет, просто, ожидание заказа (можно продолжать перед оплатой)
        // 7 — отпуск окончен, ожидание оплаты (завершение сценария)

        if point.status == 4 {
            // Если мы случайно показали другой экран (например, в okPrepay), вернёмся.
            await MainActor.run {
                if wasPumpingUI {
                    pumpPulse = true
                    phase = .pumping(progress: pumpProgress)
                } else {
                    phase = .configure
                }
            }
            return true
        }

        if point.status == 7 {
            await MainActor.run {
                pumpPulse = false
                standError = "ТРК в статусе 7 (ожидание оплаты). Завершите текущую транзакцию на стенде и попробуйте снова."
                phase = .pickColumn
            }
            trkLoadTask?.cancel()
            trkLoadTask = Task { await self.loadTrkStatusFullRange() }
            return false
        }

        if point.status == 0 {
            // Пистолет не снят: просим пользователя и ждём либо `4`, либо завершения на `7`.
            await MainActor.run {
                pumpPulse = false
                let msg = "Пожалуйста, вытащите пистолет. Затем подождите, пока ТРК перейдёт в готовность к оплате."
                standError = nil
                phase = .pistolWait(message: msg)
            }

            let deadline = Date().addingTimeInterval(120) // чтобы пользователь успел снять пистолет
            while !Task.isCancelled && Date() < deadline {
                try? await Task.sleep(nanoseconds: 900_000_000)
                if Task.isCancelled { break }

                let res = try await MobileFuelingAPI.getTrkStatus(azsNumber: azsNumber, from: fpId, to: fpId)
                guard let p2 = res.fuellingPoints.first else { continue }

                await MainActor.run {
                    upsertTrkPoint(p2)
                    clampLitersToAvailable(from: p2)
                }

                if p2.status == 4 {
                    await MainActor.run {
                        if wasPumpingUI {
                            pumpPulse = true
                            phase = .pumping(progress: pumpProgress)
                        } else {
                            phase = .configure
                        }
                    }
                    return true
                }

                if p2.status == 7 {
                    await MainActor.run {
                        pumpPulse = false
                        standError = "ТРК перешла в статус 7 (ожидание оплаты). Попробуйте начать заправку снова."
                        phase = .pickColumn
                    }
                    return false
                }
            }

            await MainActor.run {
                pumpPulse = false
                standError = "Ожидание снятия пистолета истекло. Попробуйте ещё раз."
                phase = .pickColumn
            }
            return false
        }

        // Остальные статусы — считаем колонку недоступной/занятой.
        await MainActor.run {
            pumpPulse = false
            standError = "Колонка недоступна (статус ТРК: \(point.status)). Выберите другую колонку."
            phase = .pickColumn
        }
        return false
    }
}
