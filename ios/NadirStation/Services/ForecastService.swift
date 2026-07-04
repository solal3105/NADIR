import CoreLocation
import WeatherKit

/// Prévision Apple WeatherKit : température heure par heure, de ce matin
/// à après-demain — de quoi couvrir la nuit visée, passé récent compris.
/// Le minimum est ensuite affiné à la minute par le planificateur.
struct ForecastService {

    struct NightForecast {
        let samples: [NightPlanner.Sample]
        let timeZone: TimeZone
    }

    func forecast(for coordinate: CLLocationCoordinate2D) async throws -> NightForecast {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let start = Calendar.current.startOfDay(for: .now)
        let end = start.addingTimeInterval(48 * 3600)

        let samples: [NightPlanner.Sample]
        do {
            let hourly = try await WeatherKit.WeatherService.shared.weather(
                for: location,
                including: .hourly(startDate: start, endDate: end)
            )
            samples = hourly.forecast.map { hour in
                NightPlanner.Sample(
                    date: hour.date,
                    temperature: hour.temperature.converted(to: .celsius).value
                )
            }
        } catch {
            throw StationError.weather
        }
        guard !samples.isEmpty else { throw StationError.weather }

        // L'utilisateur est à l'endroit qu'il mesure : le fuseau de l'appareil
        // est celui de la nuit visée.
        return NightForecast(samples: samples, timeZone: .current)
    }
}
