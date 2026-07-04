import Foundation

/// Les échecs possibles de la séquence, avec le contenu exact de l'écran ERREUR.
enum StationError: Error, Equatable {
    case geolocation
    case weather
    case alarmDenied

    var titleLines: [String] {
        switch self {
        case .geolocation: ["Position", "introuvable."]
        case .weather: ["Météo", "indisponible."]
        case .alarmDenied: ["Alarme", "refusée."]
        }
    }

    var message: String {
        switch self {
        case .geolocation:
            "Impossible d'obtenir ta position. Autorise la géolocalisation pour NADIR dans Réglages, puis règle à nouveau."
        case .weather:
            "Impossible de récupérer la prévision de la nuit. Vérifie ta connexion, puis règle à nouveau."
        case .alarmDenied:
            "NADIR n'est pas autorisée à programmer d'alarme. Autorise les alarmes dans Réglages, puis règle à nouveau."
        }
    }

    var checklist: String {
        switch self {
        case .geolocation:
            "› GÉOLOC ........... ✕\n› MÉTÉO NUIT ....... ○\n› ALARME ........... ○"
        case .weather:
            "› GÉOLOC ........... ✓\n› MÉTÉO NUIT ....... ✕\n› ALARME ........... ○"
        case .alarmDenied:
            "› GÉOLOC ........... ✓\n› MÉTÉO NUIT ....... ✓\n› ALARME ........... ✕"
        }
    }
}
