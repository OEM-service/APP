import CoreLocation
import MapKit
import SwiftUI
import UIKit
import Combine

private final class LocationModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var coordinate: CLLocationCoordinate2D?
    @Published var authDenied = false
    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func request() {
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .denied, .restricted:
            authDenied = true
        default:
            authDenied = false
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let c = locations.last?.coordinate else { return }
        coordinate = c
    }
}

/// Карта АЗС из `GET /api/v1/map/bbox` (без токена). После выбора — `onFinishedPick` (например, переключить вкладку «Главная»).
struct StationMapView: View {
    @EnvironmentObject private var vm: FuelingViewModel
    @Environment(\.dismiss) private var dismiss
    var onFinishedPick: () -> Void = {}

    @StateObject private var location = LocationModel()
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 55.751244, longitude: 37.618423),
        span: MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12)
    )
    @State private var pois: [MapPOI] = []
    @State private var selected: MapPOI?
    @State private var isLoading = false
    @State private var loadError: String?

    var body: some View {
        ZStack(alignment: .bottom) {
            AppTheme.backgroundGradient
                .ignoresSafeArea()

            mapLayer

            VStack(spacing: 0) {
                if location.authDenied {
                    Text("Включите геолокацию в Настройках — так карта откроется рядом с вами.")
                        .font(.caption)
                        .foregroundStyle(Color.orange.opacity(0.95))
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .background(AppTheme.card)
                }
                Spacer()
                bottomPanel
            }
        }
        .navigationTitle("Карта АЗС")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await loadPOIs() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(AppTheme.accent)
                }
                .disabled(isLoading)
            }
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    centerOnUser()
                } label: {
                    Image(systemName: "location.fill")
                        .foregroundStyle(AppTheme.accent)
                }
            }
        }
        .onAppear {
            location.request()
            Task { await loadPOIs() }
        }
        .onReceive(location.$coordinate.compactMap { $0 }) { c in
            region.center = c
        }
        .sheet(item: $selected) { poi in
            poiSheet(poi)
        }
    }

    private var mapLayer: some View {
        Map(coordinateRegion: $region, annotationItems: pois) { p in
            MapAnnotation(coordinate: CLLocationCoordinate2D(latitude: p.lat, longitude: p.lng)) {
                Button {
                    selected = p
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [AppTheme.accent, AppTheme.accent.opacity(0.4)],
                                    center: .center,
                                    startRadius: 2,
                                    endRadius: 22
                                )
                            )
                            .frame(width: 36, height: 36)
                            .shadow(color: AppTheme.accent.opacity(0.45), radius: 6, y: 2)
                        Image(systemName: "fuelpump.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color.black.opacity(0.85))
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .mapStyle(.standard)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 120)
    }

    private var bottomPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Найдено: \(pois.count)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                if isLoading {
                    ProgressView().tint(AppTheme.accent)
                }
            }
            if let loadError {
                Text(loadError)
                    .font(.caption)
                    .foregroundStyle(Color.red.opacity(0.9))
            }
            Text("Коснитесь пина — карточка и «Заправить здесь».")
                .font(.caption)
                .foregroundStyle(AppTheme.textMuted)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(AppTheme.card)
                .shadow(color: Color.black.opacity(0.06), radius: 10, y: 2)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(AppTheme.stroke, lineWidth: 1)
                )
        )
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
    }

    @ViewBuilder
    private func poiSheet(_ p: MapPOI) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(p.title)
                        .font(.title2.bold())
                        .foregroundStyle(AppTheme.textPrimary)
                    if let a = p.address, !a.isEmpty {
                        Text(a)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textMuted)
                    }
                    if let n = p.azsNumber {
                        Text("Номер АЗС: \(n)")
                            .font(.caption)
                            .foregroundStyle(AppTheme.accent)
                    }
                    PrimaryButton("Заправить здесь", icon: "fuelpump.fill") {
                        let dist: Double
                        if let u = location.coordinate {
                            dist = MapAPIService.distanceKm(from: u, to: p.lat, lng: p.lng)
                        } else {
                            dist = 0
                        }
                        let st = Station.fromMapPOI(p, distanceKm: dist)
                        vm.selectStation(st)
                        selected = nil
                        dismiss()
                        onFinishedPick()
                    }
                    .padding(.top, 8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .padding(.bottom, 28)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppTheme.backgroundGradient.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { selected = nil }
                }
            }
        }
    }

    private func centerOnUser() {
        guard let c = location.coordinate else {
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            return
        }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            region.center = c
            region.span = MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
        }
    }

    private func loadPOIs() async {
        isLoading = true
        loadError = nil
        defer { isLoading = false }
        let c = region.center
        let span = region.span
        let minLat = c.latitude - span.latitudeDelta
        let maxLat = c.latitude + span.latitudeDelta
        let minLng = c.longitude - span.longitudeDelta
        let maxLng = c.longitude + span.longitudeDelta
        do {
            let items = try await MapAPIService.fetchAZSInRegion(
                minLat: minLat,
                maxLat: maxLat,
                minLng: minLng,
                maxLng: maxLng,
                limit: 200
            )
            await MainActor.run { pois = items }
        } catch {
            await MainActor.run {
                loadError = error.localizedDescription
            }
        }
    }
}
