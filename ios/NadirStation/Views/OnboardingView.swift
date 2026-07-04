import CoreLocation
import SwiftUI

/// Premier lancement — trois temps : le concept, la position, l'alarme.
/// Chaque permission est demandée après avoir été expliquée ; refuser
/// ne bloque rien, l'app sait vivre sans.
struct OnboardingView: View {
    @Environment(StationModel.self) private var model
    @State private var flow = OnboardingFlow()
    @State private var page = 0

    var body: some View {
        VStack(spacing: 0) {
            header

            Group {
                switch page {
                case 0: concept
                case 1: locationStep
                default: alarmStep
                }
            }
            .transition(.opacity)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 32)

            Spacer(minLength: 24)

            bottom
        }
        .animation(.easeOut(duration: 0.25), value: page)
        .onChange(of: flow.locationStatus) {
            // la popup est tranchée → on enchaîne
            if page == 1 && flow.locationStatus != .notDetermined {
                Task {
                    try? await Task.sleep(for: .seconds(0.35))
                    page = 2
                }
            }
        }
        #if DEBUG
        .onAppear {
            let arguments = ProcessInfo.processInfo.arguments
            if let flag = arguments.firstIndex(of: "-onboardingPage"),
               arguments.indices.contains(flag + 1),
               let target = Int(arguments[flag + 1]) {
                page = target
            }
        }
        #endif
    }

    // MARK: En-tête

    private var header: some View {
        VStack(spacing: 16) {
            HStack {
                SectionLabel(text: "PREMIER LANCEMENT")
                Spacer()
                Text(String(format: "%02d/03", page + 1))
                    .font(Theme.mono(12))
                    .tracking(12 * 0.1)
                    .foregroundStyle(Theme.dim)
            }
            Hairline()
        }
        .padding(.horizontal, 32)
        .padding(.top, 24)
    }

    // MARK: 01 · Le concept

    private var concept: some View {
        VStack(alignment: .leading, spacing: 28) {
            NightCurveView(plan: .demo)
                .padding(.top, 36)
            StackedHeadline(
                lines: ["Le minimum", "de la nuit."],
                size: 48,
                lineHeightMultiple: 0.98,
                trackingEm: -0.02
            )
            Text("La température descend toute la nuit et touche son minimum juste avant l'aube — jamais à heure fixe. NADIR calcule cette heure et te réveille à ce moment précis : tu ouvres les fenêtres, la chaleur sort, le frais entre.")
                .font(Theme.mono(14))
                .lineSpacing(Theme.lineSpacing(size: 14, multiple: 1.75))
                .foregroundStyle(Theme.warmGray)
                .frame(maxWidth: 320, alignment: .leading)
        }
    }

    // MARK: 02 · La position

    private var locationStep: some View {
        VStack(alignment: .leading, spacing: 28) {
            HeatText(text: "⌖", size: 110)
                .frame(height: 120, alignment: .leading)
                .padding(.top, 24)
            StackedHeadline(
                lines: ["La prévision", "de chez toi."],
                size: 48,
                lineHeightMultiple: 0.98,
                trackingEm: -0.02
            )
            Text("NADIR lit la prévision météo à l'endroit exact où tu te trouves — pas celle d'une région entière. Ta position ne sert qu'à ça : elle n'est ni stockée, ni partagée, et n'est lue que pendant le réglage.")
                .font(Theme.mono(14))
                .lineSpacing(Theme.lineSpacing(size: 14, multiple: 1.75))
                .foregroundStyle(Theme.warmGray)
                .frame(maxWidth: 320, alignment: .leading)
        }
    }

    // MARK: 03 · L'alarme

    private var alarmStep: some View {
        VStack(alignment: .leading, spacing: 28) {
            HeatText(text: "ON", size: 110)
                .frame(height: 120, alignment: .leading)
                .padding(.top, 24)
            StackedHeadline(
                lines: ["Une vraie", "alarme."],
                size: 48,
                lineHeightMultiple: 0.98,
                trackingEm: -0.02
            )
            Text("Pas une notification : une alarme système, qui sonne même téléphone verrouillé ou en silencieux. Elle ne vaut que pour la nuit à venir et s'efface après avoir sonné. Si tu refuses, l'heure du minimum restera affichée — à toi de régler ton réveil.")
                .font(Theme.mono(14))
                .lineSpacing(Theme.lineSpacing(size: 14, multiple: 1.75))
                .foregroundStyle(Theme.warmGray)
                .frame(maxWidth: 320, alignment: .leading)
        }
    }

    // MARK: Pied de page

    private var bottom: some View {
        VStack(spacing: 14) {
            switch page {
            case 0:
                cta("CONTINUER") { page = 1 }
            case 1:
                if flow.locationStatus == .notDetermined {
                    cta("AUTORISER LA POSITION") { flow.requestLocation() }
                } else {
                    cta("CONTINUER") { page = 2 }
                }
                skip("PLUS TARD") { page = 2 }
            default:
                if flow.alarmDecided {
                    cta("COMMENCER") { model.finishOnboarding() }
                } else {
                    cta("AUTORISER LES ALARMES") {
                        Task { await flow.requestAlarms() }
                    }
                    skip("PLUS TARD") { model.finishOnboarding() }
                }
            }
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 20)
    }

    private func cta(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(Theme.grotesk(22))
                .tracking(22 * 0.06)
        }
        .buttonStyle(CTAButtonStyle(height: 88))
    }

    private func skip(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(Theme.mono(11, bold: true))
                .tracking(11 * 0.18)
                .foregroundStyle(Theme.dim)
                .underline()
        }
        .buttonStyle(.plain)
    }
}

/// Suivi des deux autorisations pendant l'onboarding.
@MainActor
@Observable
private final class OnboardingFlow: NSObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    private let alarms = AlarmService()

    private(set) var locationStatus: CLAuthorizationStatus = .notDetermined
    private(set) var alarmDecided = false

    override init() {
        super.init()
        locationStatus = locationManager.authorizationStatus
        alarmDecided = alarms.isDecided
        locationManager.delegate = self
    }

    func requestLocation() {
        locationManager.requestWhenInUseAuthorization()
    }

    func requestAlarms() async {
        _ = await alarms.requestAuthorization()
        alarmDecided = true
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in self.locationStatus = status }
    }
}

#Preview {
    ZStack {
        Theme.ink.ignoresSafeArea()
        OnboardingView()
    }
    .environment(StationModel())
    .preferredColorScheme(.dark)
}
