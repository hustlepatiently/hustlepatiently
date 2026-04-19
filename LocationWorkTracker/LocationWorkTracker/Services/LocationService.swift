import CoreLocation
import Foundation

enum LocationError: Error, LocalizedError {
    case unauthorized
    case timeout
    case geocodingFailed(Error)
    case noResult

    var errorDescription: String? {
        switch self {
        case .unauthorized: return "Location access denied. Enable in Settings."
        case .timeout: return "Location request timed out."
        case .geocodingFailed(let e): return "Geocoding failed: \(e.localizedDescription)"
        case .noResult: return "No location result available."
        }
    }
}

actor LocationService: NSObject {
    static let shared = LocationService()

    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation, Error>?
    private var isConfigured = false

    override init() {
        super.init()
    }

    private func configure() {
        guard !isConfigured else { return }
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.distanceFilter = kCLDistanceFilterNone
        isConfigured = true
    }

    var authorizationStatus: CLAuthorizationStatus {
        manager.authorizationStatus
    }

    func requestWhenInUseAuthorization() {
        configure()
        manager.requestWhenInUseAuthorization()
    }

    func requestAlwaysAuthorization() {
        configure()
        manager.requestAlwaysAuthorization()
    }

    func fetchCurrentLocation(timeout: TimeInterval = 15) async throws -> CLLocation {
        configure()
        let status = manager.authorizationStatus
        guard status == .authorizedAlways || status == .authorizedWhenInUse else {
            throw LocationError.unauthorized
        }

        return try await withCheckedThrowingContinuation { cont in
            self.continuation = cont
            manager.requestLocation()

            Task {
                try? await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                if let existing = self.continuation {
                    self.continuation = nil
                    existing.resume(throwing: LocationError.timeout)
                    self.manager.stopUpdatingLocation()
                }
            }
        }
    }

    func reverseGeocode(_ location: CLLocation) async throws -> (administrativeArea: String?, country: String?, isoCountryCode: String?, locality: String?) {
        let geocoder = CLGeocoder()
        let placemarks: [CLPlacemark]
        do {
            placemarks = try await geocoder.reverseGeocodeLocation(location)
        } catch {
            throw LocationError.geocodingFailed(error)
        }
        guard let placemark = placemarks.first else {
            throw LocationError.noResult
        }
        return (
            administrativeArea: placemark.administrativeArea,
            country: placemark.country,
            isoCountryCode: placemark.isoCountryCode,
            locality: placemark.locality
        )
    }

    func fetchAndCreateReading(slotType: LocationReading.SlotType, source: LocationReading.ReadingSource) async throws -> LocationReading {
        let location = try await fetchCurrentLocation()
        let geo = try await reverseGeocode(location)
        return LocationReading(
            timestamp: .now,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            administrativeArea: geo.administrativeArea,
            country: geo.country,
            isoCountryCode: geo.isoCountryCode,
            locality: geo.locality,
            accuracy: location.horizontalAccuracy,
            source: source,
            slotType: slotType
        )
    }
}

extension LocationService: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task {
            await self.resolveContinuation(with: .success(location))
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task {
            await self.resolveContinuation(with: .failure(error))
        }
    }

    private func resolveContinuation(with result: Result<CLLocation, Error>) {
        guard let cont = continuation else { return }
        continuation = nil
        switch result {
        case .success(let loc): cont.resume(returning: loc)
        case .failure(let err): cont.resume(throwing: err)
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        // Handled by the UI via polling authorizationStatus
    }
}
