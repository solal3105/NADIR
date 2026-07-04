import CoreLocation
import MapKit

/// Position en un coup : session « pendant l'utilisation » + premier fix des
/// mises à jour en direct. Échoue en `StationError.geolocation` (refus, délai).
struct LocationService {

    func currentCoordinate() async throws -> CLLocationCoordinate2D {
        let session = CLServiceSession(authorization: .whenInUse)
        defer { session.invalidate() }

        let deadline = Date.now.addingTimeInterval(15)
        do {
            for try await update in CLLocationUpdate.liveUpdates() {
                if update.authorizationDenied || update.authorizationRestricted {
                    throw StationError.geolocation
                }
                if let location = update.location {
                    return location.coordinate
                }
                if Date.now > deadline { break }
            }
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw StationError.geolocation
        }
        throw StationError.geolocation
    }
}

/// « LYON, FR » — géocodage inversé natif (MapKit), non bloquant pour la séquence.
struct GeocodeService {

    func place(for coordinate: CLLocationCoordinate2D) async -> String? {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        guard let request = MKReverseGeocodingRequest(location: location) else { return nil }
        request.preferredLocale = Locale(identifier: "fr_FR")

        guard let address = try? await request.mapItems.first?.addressRepresentations else {
            return nil
        }
        let place = address.cityWithContext(.full) ?? address.cityName
        return place?.uppercased()
    }
}
