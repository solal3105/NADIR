import SwiftUI

/// EN VEILLE — l'écran d'accueil : promesse, étapes, un seul bouton.
struct IdleView: View {
    @Environment(StationModel.self) private var model
    @State private var showAbout = false

    var body: some View {
        VStack(spacing: 0) {
            header

            Spacer(minLength: 24)

            VStack(alignment: .leading, spacing: 30) {
                StackedHeadline(
                    lines: ["Ouvre à l'heure", "la plus froide."],
                    size: 44,
                    lineHeightMultiple: 0.98,
                    trackingEm: -0.02
                )
                Text("NADIR calcule le minimum de cette nuit au-dessus de chez toi et te réveille pile à ce moment. Tu ouvres tes fenêtres : la chaleur sort, le frais entre.")
                    .font(Theme.mono(14))
                    .lineSpacing(Theme.lineSpacing(size: 14, multiple: 1.75))
                    .foregroundStyle(Theme.warmGray)
                    .frame(maxWidth: 300, alignment: .leading)
                HStack(spacing: 22) {
                    ForEach(["› GÉOLOC", "› MÉTÉO", "› ALARME"], id: \.self) { step in
                        Text(step)
                            .font(Theme.mono(12))
                            .tracking(12 * 0.16)
                            .foregroundStyle(Theme.dim)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 32)

            Spacer(minLength: 24)

            VStack(spacing: 14) {
                stateRow

                Button { model.scan() } label: {
                    HStack(spacing: 14) {
                        Text("⌖").font(.system(size: 24))
                        Text("LOCALISER & CALCULER")
                            .font(Theme.grotesk(23))
                            .tracking(23 * 0.04)
                    }
                }
                .buttonStyle(CTAButtonStyle(height: 92))
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 24)
        }
        .fullScreenCover(isPresented: $showAbout) { AboutView() }
        #if DEBUG
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("-showAbout") { showAbout = true }
        }
        #endif
    }

    /// ÉTAT · EN VEILLE — ou l'alarme déjà réglée, tappable pour la rouvrir.
    @ViewBuilder
    private var stateRow: some View {
        if let alarm = model.activeAlarm {
            HStack {
                Text("ÉTAT")
                    .foregroundStyle(Theme.dim)
                Spacer()
                Text("● RÉGLÉE · \(alarm.hhmm)")
                    .foregroundStyle(Theme.paper)
            }
            .font(Theme.mono(12))
            .tracking(12 * 0.16)
            .contentShape(Rectangle())
            .onTapGesture { model.showActiveAlarm() }
        } else {
            HStack {
                Text("ÉTAT")
                Spacer()
                Text("EN VEILLE")
            }
            .font(Theme.mono(12))
            .tracking(12 * 0.16)
            .foregroundStyle(Theme.dim)
        }
    }

    private var header: some View {
        VStack(spacing: 18) {
            HStack(spacing: 14) {
                Image("NadirLogo")
                    .resizable()
                    .frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text("NADIR")
                        .font(Theme.grotesk(18))
                        .tracking(18 * 0.02)
                        .foregroundStyle(Theme.paper)
                    Text("STATION · V1.0")
                        .font(Theme.mono(10))
                        .tracking(10 * 0.24)
                        .foregroundStyle(Theme.dim)
                        .modifier(DemoMenu())
                }
                Spacer()
                Button { showAbout = true } label: {
                    Text("?")
                        .font(Theme.mono(14, bold: true))
                        .foregroundStyle(Theme.paper)
                        .frame(width: 32, height: 32)
                        .border(Theme.paper, width: 1.5)
                }
                .buttonStyle(.plain)
            }
            Hairline()
        }
        .padding(.horizontal, 32)
        .padding(.top, 34)
    }
}

/// Accès démo (debug uniquement) : appui long sur « STATION · V1.0 »
/// pour sauter aux états de la maquette, comme les puces du prototype.
private struct DemoMenu: ViewModifier {
    #if DEBUG
    @Environment(StationModel.self) private var model

    func body(content: Content) -> some View {
        content.contextMenu {
            Button("SÉQUENCE (démo)") { model.demoSequence() }
            Button("RÉGLÉE (démo)") { model.demoDone(already: false) }
            Button("DÉJÀ RÉGLÉE (démo)") { model.demoDone(already: true) }
            Button("SANS ALARME (démo)") { model.demoDone(already: false, armed: false) }
            Button("ERREUR (démo)") { model.demoError() }
        }
    }
    #else
    func body(content: Content) -> some View { content }
    #endif
}

#Preview {
    ZStack {
        Theme.ink.ignoresSafeArea()
        IdleView()
    }
    .environment(StationModel())
    .preferredColorScheme(.dark)
}
