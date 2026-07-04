import AlarmKit
import AppIntents

/// Le bouton « Arrêter » de la sonnerie. Arrête l'alarme qui sonne,
/// annule les rappels de secours encore posés (+3 / +6 min) et efface
/// le plan — la nuit est terminée, l'accueil et le widget repassent en veille.
struct StopAlarmIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Arrêter l'alarme"
    static let isDiscoverable = false

    @Parameter(title: "Alarme")
    var alarmID: String

    init() {}

    init(alarmID: UUID) {
        self.alarmID = alarmID.uuidString
    }

    func perform() async throws -> some IntentResult {
        let manager = AlarmManager.shared
        guard let stopped = UUID(uuidString: alarmID) else { return .result() }
        try? manager.stop(id: stopped)

        // Première sonnerie arrêtée → les rappels ne doivent pas resonner
        let store = PlanStore()
        if let plan = store.load(), plan.allAlarmIDs.contains(stopped) {
            for sibling in plan.allAlarmIDs where sibling != stopped {
                try? manager.cancel(id: sibling)
            }
            store.clear()
        }
        return .result()
    }
}
