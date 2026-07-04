#if DEBUG
import AlarmKit
import Foundation

/// Diagnostics DEBUG : interroge AlarmKit directement pour vérifier
/// que les alarmes existent vraiment côté système.
/// `-dumpAlarms` écrit l'état dans Documents/alarm-state.txt,
/// `-cancelAllAlarms` purge tout, `-testRing` pose une alarme à +65 s.
@MainActor
enum AlarmDebug {

    static func handleLaunchArguments(store: PlanStore) {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-cancelAllAlarms") { cancelAll(store: store) }
        if arguments.contains("-testRing") {
            Task {
                let id = try? await AlarmService().scheduleTest(in: 65)
                dump(store: store, note: "testRing scheduled id=\(id?.uuidString ?? "ÉCHEC")")
            }
        }
        if arguments.contains("-testCascade") {
            Task {
                let cascade = try? await AlarmService().schedule(at: .now.addingTimeInterval(300))
                dump(store: store, note: "cascade main=\(cascade?.main.uuidString ?? "ÉCHEC") backups=\(cascade?.backups.count ?? 0)")
            }
        }
        if arguments.contains("-dumpAlarms") { dump(store: store) }
    }

    static func dump(store: PlanStore, note: String? = nil) {
        let manager = AlarmManager.shared
        var lines: [String] = []
        if let note { lines.append("note: \(note)") }
        lines.append("authorization: \(String(describing: manager.authorizationState))")

        let alarms = (try? manager.alarms) ?? []
        lines.append("alarms (système): \(alarms.count)")
        for alarm in alarms {
            lines.append("  - \(String(describing: alarm))")
        }

        if let plan = store.load() {
            lines.append("plan stocké: \(plan.hhmm) time=\(plan.time) alarmID=\(plan.alarmID?.uuidString ?? "nil") lieu=\(plan.place)")
        } else {
            lines.append("plan stocké: aucun")
        }

        write(lines.joined(separator: "\n"))
    }

    private static func cancelAll(store: PlanStore) {
        let manager = AlarmManager.shared
        ((try? manager.alarms) ?? []).forEach { try? manager.cancel(id: $0.id) }
        store.clear()
    }

    private static func write(_ text: String) {
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        else { return }
        try? text.write(
            to: documents.appendingPathComponent("alarm-state.txt"),
            atomically: true,
            encoding: .utf8
        )
    }
}
#endif
