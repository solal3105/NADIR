import AlarmKit
import SwiftUI

/// La « vraie alarme » : AlarmKit, une sonnerie système plein écran
/// qui sonne même en silencieux et sans l'app.
///
/// La sonnerie système ne boucle qu'environ une minute : pour être
/// infaillible, chaque activation pose une cascade — l'alarme principale
/// plus deux rappels (+3 et +6 min). Le bouton « Arrêter » (`StopAlarmIntent`)
/// coupe la sonnerie et annule le reste de la cascade.
struct AlarmService {

    struct Metadata: AlarmMetadata {}

    struct ScheduledCascade {
        let main: UUID
        let backups: [UUID]
    }

    /// Espacement des rappels de secours après l'heure principale.
    private static let backupOffsets: [TimeInterval] = [180, 360]

    private var manager: AlarmManager { .shared }

    /// Programme la cascade du point le plus froid ; échoue en `.alarmDenied` si refusée.
    func schedule(at date: Date) async throws -> ScheduledCascade {
        try await ensureAuthorized()

        let main = UUID()
        do {
            _ = try await manager.schedule(id: main, configuration: configuration(for: date, id: main))
        } catch {
            throw StationError.alarmDenied
        }

        // Rappels de secours : leur échec ne doit pas faire échouer l'activation
        var backups: [UUID] = []
        for offset in Self.backupOffsets {
            let id = UUID()
            let fireDate = date.addingTimeInterval(offset)
            if (try? await manager.schedule(id: id, configuration: configuration(for: fireDate, id: id))) != nil {
                backups.append(id)
            }
        }
        return ScheduledCascade(main: main, backups: backups)
    }

    /// Une seule sonnerie d'essai, non stockée — pour vérifier volume et sortie audio.
    func scheduleTest(in seconds: TimeInterval = 15) async throws -> UUID {
        try await ensureAuthorized()
        let id = UUID()
        do {
            _ = try await manager.schedule(
                id: id,
                configuration: configuration(
                    for: .now.addingTimeInterval(seconds),
                    id: id,
                    title: "Test — la sonnerie de NADIR"
                )
            )
        } catch {
            throw StationError.alarmDenied
        }
        return id
    }

    func cancel(_ id: UUID) {
        try? manager.cancel(id: id)
    }

    /// L'utilisateur a-t-il déjà répondu à la demande d'autorisation ?
    var isDecided: Bool {
        manager.authorizationState != .notDetermined
    }

    /// Demande l'autorisation sans rien programmer (onboarding).
    func requestAuthorization() async -> Bool {
        switch manager.authorizationState {
        case .authorized: true
        case .denied: false
        case .notDetermined: (try? await manager.requestAuthorization()) == .authorized
        @unknown default: false
        }
    }

    // MARK: Configuration

    private func configuration(
        for date: Date,
        id: UUID,
        title: LocalizedStringResource = "Ouvre les fenêtres — point le plus froid"
    ) -> AlarmManager.AlarmConfiguration<Metadata> {
        let alert = AlarmPresentation.Alert(
            title: title,
            stopButton: AlarmButton(
                text: "Arrêter",
                textColor: Theme.ink,
                systemImageName: "wind"
            )
        )
        let attributes = AlarmAttributes<Metadata>(
            presentation: AlarmPresentation(alert: alert),
            tintColor: Theme.paper
        )
        return .alarm(
            schedule: .fixed(date),
            attributes: attributes,
            stopIntent: StopAlarmIntent(alarmID: id)
        )
    }

    private func ensureAuthorized() async throws {
        switch manager.authorizationState {
        case .authorized:
            return
        case .denied:
            throw StationError.alarmDenied
        case .notDetermined:
            let state = try? await manager.requestAuthorization()
            guard state == .authorized else { throw StationError.alarmDenied }
        @unknown default:
            throw StationError.alarmDenied
        }
    }
}
