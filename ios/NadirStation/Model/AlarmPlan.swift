import Foundation

/// Résultat d'une séquence réussie : l'alarme et tout ce qu'affiche l'écran « RÉGLÉE ».
/// Persisté tel quel pour l'état « DÉJÀ RÉGLÉE ».
struct AlarmPlan: Codable, Equatable {
    var time: Date
    var hhmm: String
    var temperatureMin: Int
    var temperatureNow: Int
    var place: String
    var coords: String
    var window: String
    var curve: [Point]
    var minPoint: Point
    var label: String
    var xLabels: [HourLabel]
    var alarmID: UUID?
    /// Rappels de secours (+3 et +6 min) : la sonnerie AlarmKit ne boucle
    /// qu'une minute — on resonne tant que l'utilisateur n'a pas arrêté.
    var backupIDs: [UUID]?
    var setAt: Date
    /// Plan de maquette (previews, démo DEBUG) : ne touche jamais AlarmKit
    /// ni le stockage. Optionnel pour rester compatible avec les plans déjà stockés.
    var demo: Bool?

    var isDemo: Bool { demo ?? false }

    /// Toutes les alarmes système de ce plan (principale + rappels).
    var allAlarmIDs: [UUID] {
        (alarmID.map { [$0] } ?? []) + (backupIDs ?? [])
    }

    struct Point: Codable, Equatable {
        var x: Double
        var y: Double

        var cgPoint: CGPoint { CGPoint(x: x, y: y) }
    }

    struct HourLabel: Codable, Equatable {
        var x: Double
        var text: String
    }

    /// « −13° VS MAINTENANT »
    var deltaText: String {
        let delta = temperatureMin - temperatureNow
        let signed = delta < 0 ? "−\(abs(delta))" : delta > 0 ? "+\(delta)" : "0"
        return "\(signed)° VS MAINTENANT"
    }
}

extension AlarmPlan {
    /// Démo « armée » : comme si AlarmKit avait accepté.
    static var demoArmed: AlarmPlan {
        var plan = demo
        plan.alarmID = UUID()
        return plan
    }

    /// Valeurs exactes de la maquette (previews et démo debug) — non armée.
    static let demo = AlarmPlan(
        time: Date.now.addingTimeInterval(8 * 3600),
        hhmm: "04:17",
        temperatureMin: 11,
        temperatureNow: 24,
        place: "LYON, FR",
        coords: "45.76°N 004.83°E",
        window: "22H → 08H",
        curve: [
            .init(x: 24, y: 28), .init(x: 54, y: 44), .init(x: 84, y: 60),
            .init(x: 114, y: 78), .init(x: 146, y: 94), .init(x: 178, y: 110),
            .init(x: 208, y: 124), .init(x: 230, y: 138), .init(x: 254, y: 124),
            .init(x: 292, y: 88), .init(x: 332, y: 54),
        ],
        minPoint: .init(x: 230, y: 138),
        label: "04:17 · 11°",
        xLabels: [
            .init(x: 20, text: "22h"), .init(x: 120, text: "01h"),
            .init(x: 212, text: "04h"), .init(x: 306, text: "07h"),
        ],
        alarmID: nil,
        setAt: .now,
        demo: true
    )
}
