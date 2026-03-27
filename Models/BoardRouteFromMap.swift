import CoreLocation
import Foundation

/// Строит длины рёбер игры «Путь» из реальных координат `MapPOI` (геодезическая дуга через `CLLocation`).
enum BoardRouteFromMap {
    /// Совпадает с топологией доски: 16 узлов, 15 сегментов.
    static let waypointCount = 16

    /// Тот же bbox по умолчанию, что у `StationMapView` (центр Москва, span 0.12°).
    static func defaultBBox(
        center: CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: 55.751244, longitude: 37.618423),
        spanDegrees: Double = 0.12
    ) -> (minLat: Double, maxLat: Double, minLng: Double, maxLng: Double) {
        let h = spanDegrees / 2
        return (
            center.latitude - h,
            center.latitude + h,
            center.longitude - h,
            center.longitude + h
        )
    }

    /// Уникальные POI, порядок — по широте и долготе; первые 16 точек.
    static func pickWaypoints(from items: [MapPOI]) -> [MapPOI]? {
        var seen = Set<Int64>()
        let sorted = items.sorted {
            if $0.lat != $1.lat { return $0.lat < $1.lat }
            if $0.lng != $1.lng { return $0.lng < $1.lng }
            return $0.id < $1.id
        }
        var unique: [MapPOI] = []
        unique.reserveCapacity(waypointCount)
        for p in sorted where seen.insert(p.id).inserted {
            unique.append(p)
            if unique.count == waypointCount { break }
        }
        guard unique.count == waypointCount else { return nil }
        return unique
    }

    static func edgeStepsAndHints(from waypoints: [MapPOI]) -> (steps: [Int], hints: [String])? {
        guard waypoints.count == waypointCount else { return nil }
        var steps: [Int] = []
        var hints: [String] = []
        steps.reserveCapacity(waypointCount - 1)
        hints.reserveCapacity(waypointCount - 1)
        for i in 0..<(waypointCount - 1) {
            let a = waypoints[i]
            let b = waypoints[i + 1]
            let m = CLLocation(latitude: a.lat, longitude: a.lng)
                .distance(from: CLLocation(latitude: b.lat, longitude: b.lng))
            let st = max(1, Int((m / BoardRouteMetrics.metersPerStep).rounded()))
            steps.append(st)
            hints.append("\(shortTitle(a)) → \(shortTitle(b))")
        }
        return (steps, hints)
    }

    private static func shortTitle(_ p: MapPOI) -> String {
        let t = p.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.count <= 22 { return t.isEmpty ? "Точка" : t }
        return String(t.prefix(20)) + "…"
    }
}
