import Foundation
import WidgetKit

/// Persistance du plan d'alarme — une seule nuit, relue au lancement
/// pour l'état « DÉJÀ RÉGLÉE ». Stockée dans l'App Group pour que le
/// widget la lise ; toute écriture rafraîchit ses timelines.
struct PlanStore {
    static let appGroup = "group.com.solalgendrin.nadir"
    private static let key = "nadir.plan"

    private var defaults: UserDefaults {
        UserDefaults(suiteName: Self.appGroup) ?? .standard
    }

    func load() -> AlarmPlan? {
        guard let data = defaults.data(forKey: Self.key) else { return nil }
        return try? JSONDecoder().decode(AlarmPlan.self, from: data)
    }

    func save(_ plan: AlarmPlan) {
        guard !plan.isDemo, let data = try? JSONEncoder().encode(plan) else { return }
        defaults.set(data, forKey: Self.key)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func clear() {
        defaults.removeObject(forKey: Self.key)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
