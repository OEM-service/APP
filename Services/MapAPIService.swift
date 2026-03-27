import CoreLocation
import Foundation

enum MapAPIService {
    /// Публичный bbox (без mobile token). `kinds` — как на бэкенде, например `azs` или `azs,shop`.
    static func fetchPOIsInRegion(
        minLat: Double,
        maxLat: Double,
        minLng: Double,
        maxLng: Double,
        kinds: String,
        limit: Int = 800
    ) async throws -> [MapPOI] {
        let base = AssistantSettings.backendBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let comp = URLComponents(string: base + "/api/v1/map/bbox") else {
            throw MobileHTTPError.invalidURL
        }
        var q = comp
        q.queryItems = [
            URLQueryItem(name: "min_lat", value: String(minLat)),
            URLQueryItem(name: "max_lat", value: String(maxLat)),
            URLQueryItem(name: "min_lng", value: String(minLng)),
            URLQueryItem(name: "max_lng", value: String(maxLng)),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "kinds", value: kinds),
        ]
        guard let url = q.url else { throw MobileHTTPError.invalidURL }
        var req = URLRequest(url: url)
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            let code = (resp as? HTTPURLResponse)?.statusCode ?? -1
            throw MobileHTTPError.status(code, String(data: data, encoding: .utf8))
        }
        let decoded = try MobileJSON.decoder.decode(MapBBoxResponse.self, from: data)
        return decoded.items
    }

    /// Публичный bbox, только АЗС.
    static func fetchAZSInRegion(
        minLat: Double,
        maxLat: Double,
        minLng: Double,
        maxLng: Double,
        limit: Int = 800
    ) async throws -> [MapPOI] {
        try await fetchPOIsInRegion(
            minLat: minLat,
            maxLat: maxLat,
            minLng: minLng,
            maxLng: maxLng,
            kinds: "azs",
            limit: limit
        )
    }

    static func distanceKm(from: CLLocationCoordinate2D, to lat: Double, lng: Double) -> Double {
        let a = CLLocation(latitude: from.latitude, longitude: from.longitude)
        let b = CLLocation(latitude: lat, longitude: lng)
        return a.distance(from: b) / 1000.0
    }
}
