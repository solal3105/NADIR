import SwiftUI

/// ALARME ACTIVÉE / DÉJÀ RÉGLÉE / SANS ALARME — l'heure du point le plus froid,
/// la température qui roule, la courbe de la nuit et le levier.
/// L'alarme n'est jamais posée d'office : la séquence s'arrête à « prêt à
/// activer », et c'est le levier — vert = posée, rouge = aucune — qui
/// programme AlarmKit. À l'activation, une confirmation dit ce que l'alarme
/// fait vraiment (et pourquoi elle n'apparaît pas dans l'app Horloge).
struct DoneView: View {
    @Environment(StationModel.self) private var model
    @Environment(\.openURL) private var openURL

    @State private var displayedTemperature = 0
    @State private var leverOn = false
    @State private var showArmedConfirmation = false
    @State private var rollTask: Task<Void, Never>?

    #if DEBUG
    /// Harnais de rendu : force l'état initial — ImageRenderer ne joue pas `onAppear`.
    init(snapshotLeverOn: Bool = false, snapshotConfirmation: Bool = false) {
        _leverOn = State(initialValue: snapshotLeverOn)
        _showArmedConfirmation = State(initialValue: snapshotConfirmation)
    }
    #endif

    var body: some View {
        // Jamais de données inventées : sans plan, retour à l'accueil.
        if let plan = model.plan {
            ZStack {
                content(plan)
                if showArmedConfirmation {
                    ArmedConfirmation(hhmm: plan.hhmm) { dismissConfirmation() }
                        .transition(.opacity)
                }
            }
        } else {
            Color.clear.onAppear { model.goHome() }
        }
    }

    private func content(_ plan: AlarmPlan) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .center) {
                Text(topLabel)
                    .font(Theme.mono(12))
                    .tracking(12 * 0.22)
                    .foregroundStyle(Theme.dim)
                Spacer()
                badge
            }
            .padding(.horizontal, 32)
            .padding(.top, 26)

            VStack(alignment: .leading, spacing: 6) {
                Text("POINT LE PLUS FROID")
                    .font(Theme.mono(13))
                    .tracking(13 * 0.2)
                    .foregroundStyle(Theme.dim)
                HeatText(text: plan.hhmm)
                    .frame(height: 126, alignment: .leading)
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text("\(displayedTemperature)°")
                        .font(Theme.grotesk(40))
                        .monospacedDigit()
                        .foregroundStyle(Theme.paper)
                    Text("MINIMUM DE LA NUIT\n\(plan.deltaText)")
                        .font(Theme.mono(12))
                        .tracking(12 * 0.1)
                        .lineSpacing(Theme.lineSpacing(size: 12, multiple: 1.4))
                        .foregroundStyle(Theme.warmGray)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 32)
            .padding(.top, 12)

            NightCurveView(plan: plan)
                .padding(.horizontal, 24)
                .padding(.top, 18)

            VStack(spacing: 0) {
                metaRow(key: "LIEU", value: plan.place)
                metaRow(key: "FENÊTRE ANALYSÉE", value: plan.window)
            }
            .padding(.horizontal, 32)
            .padding(.top, 4)

            Spacer(minLength: 12)

            VStack(spacing: 12) {
                LeverToggle(isOn: leverOn) { toggleLever() }
                Text(note(for: plan))
                    .font(Theme.mono(11))
                    .tracking(11 * 0.1)
                    .foregroundStyle(Theme.dim)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 8)
        }
        .onAppear { start(with: plan) }
        .onDisappear { rollTask?.cancel() }
    }

    // MARK: États du levier

    private var topLabel: String {
        if model.alreadySet { return "DÉJÀ RÉGLÉE" }
        return model.isArmed ? "ALARME ACTIVÉE" : "SANS ALARME"
    }

    /// Retour à l'accueil — l'état de l'alarme est dit par le libellé et le levier.
    private var badge: some View {
        Button { model.goHome() } label: {
            Text("‹ ACCUEIL")
                .font(Theme.mono(12, bold: true))
                .tracking(12 * 0.1)
                .foregroundStyle(Theme.paper)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .border(Theme.paper, width: 1.5)
        }
        .buttonStyle(.plain)
    }

    private func note(for plan: AlarmPlan) -> String {
        if model.isArmed || model.alreadySet {
            return "NE SONNE QUE CETTE NUIT · S'EFFACE APRÈS"
        }
        return "GLISSE SUR ON POUR ACTIVER · OU RÈGLE TON RÉVEIL SUR \(plan.hhmm)"
    }

    private func metaRow(key: String, value: String) -> some View {
        HStack {
            Text(key).foregroundStyle(Theme.dim)
            Spacer()
            Text(value).foregroundStyle(Theme.paper)
        }
        .font(Theme.mono(13))
        .padding(.vertical, 11)
        .overlay(alignment: .top) { Hairline(color: Theme.hairlineRow) }
    }

    /// Mode normal : la température roule de « maintenant » au minimum.
    /// Mode « déjà réglée » : tout est posé. Le levier, lui, dit toujours
    /// l'état réel de l'alarme au moment où l'écran apparaît.
    @MainActor
    private func start(with plan: AlarmPlan) {
        rollTask?.cancel()
        leverOn = model.isArmed
        if model.alreadySet {
            displayedTemperature = plan.temperatureMin
            return
        }

        displayedTemperature = plan.temperatureNow
        rollTask = Task {
            while displayedTemperature > plan.temperatureMin {
                try? await Task.sleep(for: .seconds(0.055))
                guard !Task.isCancelled else { return }
                displayedTemperature -= 1
            }
        }
    }

    private func toggleLever() {
        if leverOn { turnOff() } else { turnOn() }
    }

    /// OFF → ON : la vraie programmation AlarmKit, puis la confirmation —
    /// affichée seulement après le succès réel, jamais avant. Refusée → Réglages.
    private func turnOn() {
        Task {
            if await model.activate() {
                leverOn = true
                // le temps que le levier finisse sa course
                try? await Task.sleep(for: .seconds(0.45))
                withAnimation(.timingCurve(0.2, 0.85, 0.2, 1, duration: 0.3)) {
                    showArmedConfirmation = true
                }
            } else if let url = URL(string: UIApplication.openSettingsURLString) {
                openURL(url)
            }
        }
    }

    private func dismissConfirmation() {
        withAnimation(.timingCurve(0.2, 0.85, 0.2, 1, duration: 0.25)) {
            showArmedConfirmation = false
        }
    }

    /// ON → OFF : annule l'alarme et reste ici — la chip devient ‹ ACCUEIL.
    private func turnOff() {
        guard leverOn else { return }
        leverOn = false
        model.deactivate()
    }
}

/// Confirmation d'activation : ce que l'alarme fait vraiment, et les deux
/// pièges qui rendent une sonnerie silencieuse (volume Sonnerie à zéro,
/// casque connecté). Le bouton TESTER pose une sonnerie d'essai à 15 s
/// pour vérifier en conditions réelles. N'apparaît qu'après un `schedule`
/// réussi côté système, jamais avant.
private struct ArmedConfirmation: View {
    let hhmm: String
    let dismiss: () -> Void

    @State private var testState = TestState.idle

    private enum TestState {
        case idle, scheduled, failed
    }

    var body: some View {
        ZStack {
            Theme.ink.opacity(0.86)
                .ignoresSafeArea()
                .onTapGesture(perform: dismiss)

            VStack(alignment: .leading, spacing: 0) {
                Text("● ALARME ACTIVÉE")
                    .font(Theme.mono(12, bold: true))
                    .tracking(12 * 0.22)
                    .foregroundStyle(Theme.armed)

                Text(hhmm)
                    .font(Theme.grotesk(54))
                    .foregroundStyle(Theme.paper)
                    .padding(.top, 10)

                Hairline()
                    .padding(.top, 16)

                VStack(alignment: .leading, spacing: 13) {
                    fact("Sonne même en silencieux, téléphone verrouillé, app fermée — et resonne à +3 et +6 min tant que tu n'appuies pas sur Arrêter.")
                    fact("Au volume « Sonnerie et alertes » : vérifie qu'il n'est pas au minimum.")
                    fact("AirPods ou casque connectés : la sonnerie part dedans.")
                    fact("N'apparaît pas dans l'app Horloge — elle s'affiche sur l'écran verrouillé en sonnant.")
                }
                .padding(.top, 18)

                Button {
                    scheduleTest()
                } label: {
                    Text(testLabel)
                        .font(Theme.mono(13, bold: true))
                        .tracking(13 * 0.08)
                        .foregroundStyle(testState == .idle ? Theme.paper : Theme.dim)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .border(testState == .idle ? Theme.paper : Theme.dim, width: 1.5)
                }
                .buttonStyle(.plain)
                .disabled(testState != .idle)
                .padding(.top, 24)

                Button(action: dismiss) {
                    Text("COMPRIS")
                        .font(Theme.grotesk(20))
                        .tracking(20 * 0.06)
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Theme.paper)
                }
                .buttonStyle(.plain)
                .padding(.top, 10)
            }
            .padding(26)
            .background(Theme.ink)
            .border(Theme.paper, width: 2)
            .padding(.horizontal, 28)
        }
    }

    private var testLabel: String {
        switch testState {
        case .idle: "TESTER LA SONNERIE · DANS 15 S"
        case .scheduled: "SONNERIE D'ESSAI POSÉE · VERROUILLE L'ÉCRAN"
        case .failed: "TEST IMPOSSIBLE · ALARMES REFUSÉES"
        }
    }

    /// Une seule sonnerie d'essai, hors cascade et hors stockage.
    private func scheduleTest() {
        Task {
            do {
                _ = try await AlarmService().scheduleTest()
                testState = .scheduled
            } catch {
                testState = .failed
            }
        }
    }

    private func fact(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("›")
                .font(Theme.mono(13))
                .foregroundStyle(Theme.dim)
            Text(text)
                .font(Theme.mono(13))
                .lineSpacing(Theme.lineSpacing(size: 13, multiple: 1.6))
                .foregroundStyle(Theme.warmGray)
        }
    }
}

#if DEBUG
#Preview {
    ZStack {
        Theme.ink.ignoresSafeArea()
        DoneView()
    }
    .environment({
        let model = StationModel()
        model.demoDone(already: false)
        return model
    }())
    .preferredColorScheme(.dark)
}
#endif
