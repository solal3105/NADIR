import CoreLocation
import Foundation

/// Transforme la prévision de la nuit en plan d'alarme :
/// fenêtre 22 h → 08 h, minimum thermique, projection dans la géométrie du design.
enum NightPlanner {

    struct Sample: Equatable {
        let date: Date
        let temperature: Double
    }

    // Géométrie de la courbe (reprise de NADIR.dc.html)
    private static let xRange = (min: 24.0, max: 332.0)
    private static let yRange = (top: 28.0, bottom: 138.0)

    static func plan(
        samples: [Sample],
        timeZone: TimeZone,
        coordinate: CLLocationCoordinate2D,
        place: String?,
        now: Date = .now
    ) -> AlarmPlan? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let window = nightWindow(now: now, calendar: calendar)
        let night = samples.filter { $0.date >= window.start && $0.date <= window.end }
        let eligible = night.filter { $0.date >= now.addingTimeInterval(60) }
        guard night.count >= 3, !eligible.isEmpty else { return nil }

        let coldest = eligible.min { $0.temperature < $1.temperature } ?? eligible[0]
        // Raffinement borné à la fenêtre : jamais après 08 h ni avant maintenant
        let alarmDate = min(
            max(refinedMinimum(around: coldest, in: samples), now.addingTimeInterval(60)),
            window.end
        )

        // Température actuelle : l'échantillon le plus proche de maintenant
        let current = samples.min {
            abs($0.date.timeIntervalSince(now)) < abs($1.date.timeIntervalSince(now))
        } ?? coldest

        // Projection dans l'espace 345 × 158 du design
        let span = window.end.timeIntervalSince(window.start)
        let temps = night.map(\.temperature)
        let tMin = temps.min() ?? 0
        let tMax = temps.max() ?? 1
        func x(_ date: Date) -> Double {
            xRange.min + date.timeIntervalSince(window.start) / span * (xRange.max - xRange.min)
        }
        func y(_ temp: Double) -> Double {
            guard tMax > tMin else { return (yRange.top + yRange.bottom) / 2 }
            return yRange.bottom - (temp - tMin) / (tMax - tMin) * (yRange.bottom - yRange.top)
        }

        // Un libellé d'heure toutes les 3 h à partir du début de fenêtre
        var xLabels: [AlarmPlan.HourLabel] = []
        var tick = window.start
        while tick < window.end {
            let tickX = x(tick)
            if tickX <= xRange.max - 12 {
                let hour = calendar.component(.hour, from: tick)
                xLabels.append(.init(x: tickX, text: String(format: "%02dh", hour)))
            }
            tick = tick.addingTimeInterval(3 * 3600)
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        formatter.timeZone = timeZone
        let hhmm = formatter.string(from: alarmDate)
        let minRounded = Int(coldest.temperature.rounded())

        let windowText = String(
            format: "%02dH → %02dH",
            calendar.component(.hour, from: window.start),
            calendar.component(.hour, from: window.end)
        )

        return AlarmPlan(
            time: alarmDate,
            hhmm: hhmm,
            temperatureMin: minRounded,
            temperatureNow: Int(current.temperature.rounded()),
            place: place ?? Format.coords(coordinate),
            coords: Format.coords(coordinate),
            window: windowText,
            curve: night.map { .init(x: x($0.date), y: y($0.temperature)) },
            minPoint: .init(x: x(coldest.date), y: y(coldest.temperature)),
            label: "\(hhmm) · \(minRounded)°",
            xLabels: xLabels,
            alarmID: nil,
            setAt: now
        )
    }

    /// La nuit visée : 22 h → 08 h. Avant 07 h 30, la nuit en cours
    /// (affichée depuis 00 h, début des données) ; sinon la nuit à venir.
    static func nightWindow(now: Date, calendar: Calendar) -> (start: Date, end: Date) {
        let midnight = calendar.startOfDay(for: now)
        let cutoff = midnight.addingTimeInterval(7.5 * 3600)
        if now < cutoff {
            return (start: midnight, end: midnight.addingTimeInterval(8 * 3600))
        }
        return (
            start: midnight.addingTimeInterval(22 * 3600),
            end: midnight.addingTimeInterval(32 * 3600)
        )
    }

    /// Raffinement à la minute : sommet de la parabole passant
    /// par le minimum et ses deux voisins.
    private static func refinedMinimum(around coldest: Sample, in samples: [Sample]) -> Date {
        guard
            let index = samples.firstIndex(of: coldest),
            index > 0, index < samples.count - 1
        else { return coldest.date }

        let a = samples[index - 1].temperature
        let b = coldest.temperature
        let c = samples[index + 1].temperature
        let denominator = a - 2 * b + c
        guard denominator > 0 else { return coldest.date }

        let step = samples[index + 1].date.timeIntervalSince(coldest.date)
        let offset = min(0.5, max(-0.5, (a - c) / (2 * denominator)))
        let refined = coldest.date.addingTimeInterval((offset * step / 60).rounded() * 60)
        return refined
    }
}

enum Format {
    /// « 45.76°N 004.83°E » — latitude sur 2 chiffres, longitude sur 3.
    static func coords(_ coordinate: CLLocationCoordinate2D) -> String {
        let lat = String(format: "%05.2f", abs(coordinate.latitude))
        let lon = String(format: "%06.2f", abs(coordinate.longitude))
        let ns = coordinate.latitude >= 0 ? "N" : "S"
        let ew = coordinate.longitude >= 0 ? "E" : "W"
        return "\(lat)°\(ns) \(lon)°\(ew)"
    }

    static let coordsPlaceholder = "··.··°N ···.··°E"
}
