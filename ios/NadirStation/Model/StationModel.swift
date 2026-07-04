import Foundation
import Observation

/// Machine à états de la station — un écran, un geste.
/// Reprend la chorégraphie du prototype (650 / 750 / 850 / 800 / 400 ms) :
/// chaque étape réelle dure au moins son temps de maquette.
@MainActor
@Observable
final class StationModel {

    enum Phase: Equatable {
        case splash
        case onboarding
        case idle
        case working
        case done
        case error(StationError)
    }

    private static let onboardedKey = "nadir.onboarded"

    struct LogRow: Identifiable, Equatable {
        let id = UUID()
        let text: String
        var mark = ""
    }

    private(set) var phase: Phase = .splash
    private(set) var logs: [LogRow] = []
    private(set) var segmentsFilled = 0
    private(set) var coordsText = Format.coordsPlaceholder
    private(set) var plan: AlarmPlan?
    private(set) var alreadySet = false

    private let location = LocationService()
    private let weather = ForecastService()
    private let geocode = GeocodeService()
    private let alarms = AlarmService()
    private let store = PlanStore()

    private var runTask: Task<Void, Never>?
    private var segmentsTask: Task<Void, Never>?

    // MARK: Entrées

    /// Fin du splash : onboarding au premier lancement, sinon
    /// alarme encore à venir → « DÉJÀ RÉGLÉE », ou repos.
    func enter() {
        guard phase == .splash else { return }
        guard UserDefaults.standard.bool(forKey: Self.onboardedKey) else {
            phase = .onboarding
            return
        }
        resolveHome()
    }

    /// COMMENCER : l'onboarding ne se remontre plus.
    func finishOnboarding() {
        UserDefaults.standard.set(true, forKey: Self.onboardedKey)
        resolveHome()
    }

    private func resolveHome() {
        if let saved = store.load(), saved.time > .now {
            plan = saved
            alreadySet = true
            phase = .done
        } else {
            store.clear()
            phase = .idle
        }
    }

    /// LOCALISER & CALCULER / RÉESSAYER — la mesure seule, sans poser d'alarme.
    func scan() {
        runTask?.cancel()
        runTask = Task { await run() }
    }

    /// Levier sur OFF : annule vraiment l'alarme, mais reste sur l'écran —
    /// l'heure demeure consultable, le levier permet de réarmer.
    /// Un plan de démo ne touche ni AlarmKit ni le stockage.
    func deactivate() {
        guard let current = plan else { return }
        if !current.isDemo {
            current.allAlarmIDs.forEach { alarms.cancel($0) }
            store.clear()
        }
        plan?.alarmID = nil
        plan?.backupIDs = nil
        alreadySet = false
    }

    /// Bouton ACCUEIL de l'écran de résultat.
    func goHome() {
        cancelWork()
        runTask?.cancel()
        plan = nil
        alreadySet = false
        phase = .idle
    }

    /// L'alarme encore à venir, s'il y en a une (affichée sur l'accueil).
    var activeAlarm: AlarmPlan? {
        guard let saved = store.load(), saved.alarmID != nil, saved.time > .now else { return nil }
        return saved
    }

    /// Depuis l'accueil : rouvrir l'écran de l'alarme réglée.
    func showActiveAlarm() {
        guard let saved = activeAlarm else { return }
        plan = saved
        alreadySet = true
        phase = .done
    }

    /// L'alarme est-elle réellement posée côté système ?
    var isArmed: Bool { plan?.alarmID != nil }

    /// Levier sur ON : l'unique endroit qui programme AlarmKit — l'alarme
    /// n'existe jamais sans ce geste. Une alarme précédente encore posée
    /// est remplacée, jamais doublée. `false` si refusée — la vue ouvre
    /// alors les Réglages. Un plan de démo ne bascule que visuellement.
    func activate() async -> Bool {
        guard var draft = plan, draft.alarmID == nil else { return isArmed }
        if draft.isDemo {
            plan?.alarmID = UUID()
            return true
        }
        do {
            let previousIDs = store.load()?.allAlarmIDs ?? []
            let cascade = try await alarms.schedule(at: draft.time)
            draft.alarmID = cascade.main
            draft.backupIDs = cascade.backups
            previousIDs.forEach { alarms.cancel($0) }
            store.save(draft)
            plan = draft
            return true
        } catch {
            return false
        }
    }

    // MARK: Séquence

    private func run() async {
        cancelWork()
        phase = .working
        logs = []
        segmentsFilled = 0
        coordsText = Format.coordsPlaceholder

        do {
            // 01 · GÉOLOCALISATION
            pushLog("› GÉOLOCALISATION")
            let coordinate = try await atLeast(0.65) { [location] in
                try await location.currentCoordinate()
            }
            try Task.checkCancellation()
            mark(0)
            coordsText = Format.coords(coordinate)

            // 02 · PRÉVISION NUIT (le lieu se résout en parallèle, sans bloquer)
            pushLog("› PRÉVISION NUIT")
            async let placeTask = geocode.place(for: coordinate)
            let forecast = try await atLeast(0.75) { [weather] in
                try await weather.forecast(for: coordinate)
            }
            try Task.checkCancellation()
            mark(1)

            // 03 · MINIMUM THERMIQUE
            pushLog("› MINIMUM THERMIQUE")
            fillSegments()
            let place = await placeTask
            guard let draft = NightPlanner.plan(
                samples: forecast.samples,
                timeZone: forecast.timeZone,
                coordinate: coordinate,
                place: place
            ) else { throw StationError.weather }
            try await Task.sleep(for: .seconds(0.85))
            mark(2)

            // 04 · PRÊT À ACTIVER — la station ne pose jamais l'alarme elle-même :
            // seul le levier, un geste explicite, programme AlarmKit (`activate`).
            pushLog("› PRÊT À ACTIVER")
            plan = draft
            try await Task.sleep(for: .seconds(0.8))
            mark(3)

            try await Task.sleep(for: .seconds(0.4))
            alreadySet = false
            phase = .done
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            phase = .error((error as? StationError) ?? .weather)
        }
    }

    /// Exécute `body` en garantissant une durée minimale (chorégraphie du prototype).
    private func atLeast<T: Sendable>(
        _ seconds: Double,
        _ body: @escaping @Sendable () async throws -> T
    ) async throws -> T {
        async let pace: Void = Task.sleep(for: .seconds(seconds))
        let value = try await body()
        try await pace
        return value
    }

    private func cancelWork() {
        segmentsTask?.cancel()
        segmentsTask = nil
    }

    private func pushLog(_ text: String) {
        logs.append(LogRow(text: text))
    }

    private func mark(_ index: Int, _ glyph: String = "✓") {
        guard logs.indices.contains(index) else { return }
        logs[index].mark = glyph
    }

    /// 12 segments remplis un à un, toutes les 70 ms.
    private func fillSegments() {
        segmentsTask?.cancel()
        segmentsTask = Task {
            for step in 1...12 {
                try? await Task.sleep(for: .seconds(0.07))
                guard !Task.isCancelled else { return }
                segmentsFilled = step
            }
        }
    }

    // MARK: Démo (debug uniquement — parité avec les boutons du prototype)

    #if DEBUG
    func demoDone(already: Bool, armed: Bool = true) {
        cancelWork()
        runTask?.cancel()
        plan = armed ? .demoArmed : .demo
        alreadySet = already
        phase = .done
    }

    func demoError() {
        cancelWork()
        runTask?.cancel()
        phase = .error(.weather)
    }

    /// SÉQUENCE du prototype : même chorégraphie, données de maquette, sans alarme.
    func demoSequence() {
        runTask?.cancel()
        runTask = Task { await runDemo() }
    }

    private func runDemo() async {
        cancelWork()
        phase = .working
        logs = []
        segmentsFilled = 0
        coordsText = Format.coordsPlaceholder

        do {
            pushLog("› GÉOLOCALISATION")
            try await Task.sleep(for: .seconds(0.65))
            mark(0)
            coordsText = AlarmPlan.demo.coords

            pushLog("› PRÉVISION NUIT")
            try await Task.sleep(for: .seconds(0.75))
            mark(1)

            pushLog("› MINIMUM THERMIQUE")
            fillSegments()
            try await Task.sleep(for: .seconds(0.85))
            mark(2)

            pushLog("› PRÊT À ACTIVER")
            try await Task.sleep(for: .seconds(0.8))
            mark(3)

            try await Task.sleep(for: .seconds(0.4))
            plan = .demo
            alreadySet = false
            phase = .done
        } catch { return }
    }

    /// États pilotables au lancement : `-demoState idle|sequence|done|already|error`.
    func applyLaunchArguments() {
        let arguments = ProcessInfo.processInfo.arguments
        AlarmDebug.handleLaunchArguments(store: store)
        guard
            let flag = arguments.firstIndex(of: "-demoState"),
            arguments.indices.contains(flag + 1)
        else { return }

        switch arguments[flag + 1] {
        case "idle": phase = .idle
        case "onboarding": phase = .onboarding
        case "sequence": demoSequence()
        case "done": demoDone(already: false)
        case "already": demoDone(already: true)
        case "consult": demoDone(already: false, armed: false)
        case "error": demoError()
        case "scan": scan()   // séquence réelle (géoloc + météo), sans alarme
        default: break
        }
    }
    #endif
}
