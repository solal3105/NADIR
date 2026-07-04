import SwiftUI

/// À PROPOS — le nom, le principe, la science.
/// Même langage que la station : encre, mono, hairlines, dégradé « heat ».
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Theme.ink.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        definition
                        ZenithDiagram()
                            .padding(.top, 44)
                        sections
                        credit
                        footer
                    }
                    .padding(.horizontal, 32)
                    .padding(.top, 36)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: En-tête

    private var header: some View {
        VStack(spacing: 16) {
            HStack {
                SectionLabel(text: "À PROPOS")
                Spacer()
                Button { dismiss() } label: {
                    Text("✕")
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
        .padding(.top, 24)
    }

    // MARK: Le nom

    private var definition: some View {
        VStack(alignment: .leading, spacing: 14) {
            HeatText(text: "NADIR", size: 76)
                .frame(height: 80, alignment: .leading)

            Text("N. M. · DE L'ARABE NAẒĪR, « L'OPPOSÉ »")
                .font(Theme.mono(11))
                .tracking(11 * 0.18)
                .foregroundStyle(Theme.dim)

            Text("Le point exactement sous tes pieds, à la verticale — l'opposé du zénith. Ici, c'est le nadir thermique : le point le plus bas de la courbe des températures, l'instant le plus froid de la nuit.")
                .font(Theme.grotesk(18, .medium))
                .lineSpacing(Theme.lineSpacing(size: 18, multiple: 1.42, mono: false))
                .foregroundStyle(Theme.paper)
        }
    }

    // MARK: Les principes

    private var sections: some View {
        VStack(alignment: .leading, spacing: 0) {
            section(
                number: "01",
                title: "L'heure la plus froide",
                body: "La nuit, le sol rayonne sa chaleur vers le ciel et n'en reçoit plus : la température descend jusqu'à l'aube. Le minimum tombe juste avant le lever du soleil — jamais à heure fixe. Il dépend du ciel, du vent, de l'endroit exact où tu es. C'est ce minimum que NADIR calcule."
            )
            section(
                number: "02",
                title: "Ouvrir au bon moment",
                body: "Ouvrir à cette heure-là, c'est du rafraîchissement passif : l'air le plus frais des vingt-quatre heures entre, et les murs évacuent la chaleur accumulée la veille. Quelques degrés gagnés à ce moment-là durent une bonne partie du lendemain. Trop tôt, l'air est encore tiède ; trop tard, le soleil chauffe déjà."
            )
            section(
                number: "03",
                title: "La mesure",
                body: "NADIR lit la prévision Apple Weather au-dessus de ta position, heure par heure, cherche le minimum sur la fenêtre 22 h → 08 h, puis l'affine à la minute par interpolation. La courbe affichée est celle de ta nuit — pas une moyenne de saison."
            )
            section(
                number: "04",
                title: "Une seule nuit",
                body: "Une alarme à la fois. Elle sonne à l'heure du minimum, tu ouvres, elle s'efface. Chaque nuit a son propre nadir : reviens le soir, recommence."
            )
        }
        .padding(.top, 44)
    }

    private func section(number: String, title: String, body text: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Hairline()
            HStack(alignment: .firstTextBaseline, spacing: 14) {
                Text(number)
                    .font(Theme.mono(12))
                    .foregroundStyle(Theme.dim)
                Text(title)
                    .font(Theme.grotesk(22))
                    .foregroundStyle(Theme.paper)
            }
            .padding(.top, 16)
            Text(text)
                .font(Theme.mono(13))
                .lineSpacing(Theme.lineSpacing(size: 13, multiple: 1.75))
                .foregroundStyle(Theme.warmGray)
        }
        .padding(.bottom, 34)
    }

    // MARK: Crédit

    private var credit: some View {
        VStack(alignment: .leading, spacing: 14) {
            Hairline()
            Text("CONÇUE ET DÉVELOPPÉE PAR")
                .font(Theme.mono(11))
                .tracking(11 * 0.22)
                .foregroundStyle(Theme.dim)
                .padding(.top, 16)
            VStack(alignment: .leading, spacing: 6) {
                Text("Solal Gendrin")
                    .font(Theme.grotesk(22))
                    .foregroundStyle(Theme.paper)
                Text("Conseiller métropolitain écologiste · Métropole de Lyon")
                    .font(Theme.mono(12))
                    .lineSpacing(Theme.lineSpacing(size: 12, multiple: 1.6))
                    .foregroundStyle(Theme.warmGray)
            }
        }
        .padding(.bottom, 34)
    }

    // MARK: Pied de page

    private var footer: some View {
        VStack(alignment: .leading, spacing: 14) {
            Hairline()
            Text("NADIR · STATION V1.0")
                .font(Theme.mono(10))
                .tracking(10 * 0.2)
                .foregroundStyle(Theme.dim)
                .padding(.top, 16)
            // Attribution requise par WeatherKit
            Link(destination: URL(string: "https://weatherkit.apple.com/legal-attribution.html")!) {
                Text("DONNÉES MÉTÉO \u{F8FF} WEATHER · MENTIONS LÉGALES")
                    .font(Theme.mono(10))
                    .tracking(10 * 0.2)
                    .foregroundStyle(Theme.dim)
                    .underline()
            }
        }
        .padding(.bottom, 44)
    }
}

/// L'axe vertical de l'observateur : zénith au-dessus, nadir au-dessous.
/// Le nadir porte le point-repère de la courbe — c'est lui qu'on vise.
private struct ZenithDiagram: View {
    private let height: CGFloat = 210

    var body: some View {
        GeometryReader { geo in
            let midX = geo.size.width / 2
            let horizonY = height / 2

            ZStack(alignment: .topLeading) {
                // axe vertical pointillé, du zénith au nadir
                Path { path in
                    path.move(to: CGPoint(x: midX, y: 26))
                    path.addLine(to: CGPoint(x: midX, y: height - 30))
                }
                .stroke(Theme.paper, style: StrokeStyle(lineWidth: 1, dash: [3, 4]))

                // horizon
                Path { path in
                    path.move(to: CGPoint(x: 0, y: horizonY))
                    path.addLine(to: CGPoint(x: geo.size.width, y: horizonY))
                }
                .stroke(Theme.gridLine, lineWidth: 1)

                // l'observateur, posé sur l'horizon
                Circle()
                    .fill(Theme.paper)
                    .frame(width: 7, height: 7)
                    .position(x: midX, y: horizonY)

                // le nadir — le point qu'on vise, marqué comme sur la courbe
                Circle()
                    .fill(Theme.ink)
                    .stroke(Theme.paper, lineWidth: 2.5)
                    .frame(width: 11, height: 11)
                    .position(x: midX, y: height - 30)

                label("ZÉNITH", color: Theme.dim)
                    .position(x: midX, y: 10)
                label("TOI", color: Theme.dim)
                    .position(x: midX + 42, y: horizonY)
                label("HORIZON", color: Theme.dim)
                    .position(x: geo.size.width - 34, y: horizonY - 14)
                label("NADIR", color: Theme.paper, bold: true)
                    .position(x: midX, y: height - 6)
            }
        }
        .frame(height: height)
    }

    private func label(_ text: String, color: Color, bold: Bool = false) -> some View {
        Text(text)
            .font(Theme.mono(11, bold: bold))
            .tracking(11 * 0.18)
            .foregroundStyle(color)
            .fixedSize()
    }
}

#Preview {
    AboutView()
}
