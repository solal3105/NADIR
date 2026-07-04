import SwiftUI

/// La vue du widget — une seule fonction : l'heure du point le plus froid
/// et la courbe de la nuit, dans le langage de la station.
/// Partagée avec l'app (harnais de rendu DEBUG).
struct ColdestPointView: View {
    enum Layout {
        case small, medium
    }

    let plan: AlarmPlan?
    let layout: Layout

    var body: some View {
        switch layout {
        case .small: small
        case .medium: medium
        }
    }

    // MARK: Petit — l'heure au-dessus de la courbe

    private var small: some View {
        VStack(alignment: .leading, spacing: 4) {
            label("POINT LE PLUS FROID")
            time(size: 38)
            Spacer(minLength: 6)
            curve
                .frame(height: 38)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Moyen — l'heure à gauche, la nuit à droite

    private var medium: some View {
        HStack(alignment: .top, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                label("POINT LE PLUS FROID")
                time(size: 46)
                Spacer(minLength: 4)
                if let plan {
                    HStack(spacing: 8) {
                        Text("● ON")
                            .font(Theme.mono(9, bold: true))
                            .tracking(0.9)
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 4)
                            .background(Theme.paper)
                        Text("\(plan.temperatureMin)° MINIMUM")
                            .font(Theme.mono(9))
                            .tracking(0.9)
                            .foregroundStyle(Theme.dim)
                            .lineLimit(1)
                    }
                } else {
                    Text("OUVRE L'APP POUR RÉGLER L'ALARME")
                        .font(Theme.mono(9))
                        .tracking(0.9)
                        .foregroundStyle(Theme.dim)
                        .lineLimit(2)
                }
            }
            .frame(width: 138, alignment: .leading)

            VStack(spacing: 4) {
                curve
                if let plan {
                    hourLabels(plan)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Éléments

    private func label(_ text: String) -> some View {
        Text(text)
            .font(Theme.mono(8))
            .tracking(8 * 0.18)
            .foregroundStyle(Theme.dim)
    }

    @ViewBuilder
    private func time(size: CGFloat) -> some View {
        if let plan {
            HeatText(text: plan.hhmm, size: size)
                .frame(height: size * 1.02, alignment: .leading)
        } else {
            Text("--:--")
                .font(Theme.grotesk(size))
                .tracking(-5 * size / 124)
                .foregroundStyle(Theme.leverOff)
                .frame(height: size * 1.02, alignment: .leading)
        }
    }

    @ViewBuilder
    private var curve: some View {
        if let plan {
            WidgetCurve(plan: plan)
        } else {
            EmptyCurve()
        }
    }

    private func hourLabels(_ plan: AlarmPlan) -> some View {
        GeometryReader { geo in
            ForEach(plan.xLabels, id: \.x) { hour in
                Text(hour.text)
                    .font(Theme.mono(8))
                    .foregroundStyle(Theme.dim)
                    .fixedSize()
                    .offset(x: WidgetCurve.normalizedX(hour.x) * geo.size.width)
            }
        }
        .frame(height: 10)
    }
}

/// La courbe de la nuit, projetée depuis l'espace du design (x 24…332, y 24…140).
struct WidgetCurve: View {
    let plan: AlarmPlan

    static func normalizedX(_ x: Double) -> CGFloat {
        CGFloat((x - 24) / (332 - 24))
    }
    private static func normalizedY(_ y: Double) -> CGFloat {
        CGFloat((y - 24) / (140 - 24))
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let minX = Self.normalizedX(plan.minPoint.x) * w
            let minY = Self.normalizedY(plan.minPoint.y) * h

            ZStack {
                // grille discrète, comme l'écran de résultat
                Path { path in
                    for line in [0.345, 0.69, 1.0] {
                        path.move(to: CGPoint(x: 0, y: line * h))
                        path.addLine(to: CGPoint(x: w, y: line * h))
                    }
                }
                .stroke(Theme.gridLine, lineWidth: 1)

                // repère pointillé du minimum
                Path { path in
                    path.move(to: CGPoint(x: minX, y: 0))
                    path.addLine(to: CGPoint(x: minX, y: minY))
                }
                .stroke(Theme.paper, style: StrokeStyle(lineWidth: 1, dash: [2.5, 3.5]))

                // la nuit
                Path { path in
                    let points = plan.curve.map {
                        CGPoint(x: Self.normalizedX($0.x) * w, y: Self.normalizedY($0.y) * h)
                    }
                    guard let first = points.first else { return }
                    path.move(to: first)
                    points.dropFirst().forEach { path.addLine(to: $0) }
                }
                .stroke(Theme.paper, lineWidth: 2)

                // le point visé
                Circle()
                    .fill(Theme.ink)
                    .stroke(Theme.paper, lineWidth: 2)
                    .frame(width: 8, height: 8)
                    .position(x: minX, y: minY)
            }
        }
    }
}

/// En veille : une nuit encore plate.
private struct EmptyCurve: View {
    var body: some View {
        GeometryReader { geo in
            Path { path in
                path.move(to: CGPoint(x: 0, y: geo.size.height * 0.6))
                path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height * 0.6))
            }
            .stroke(Theme.dim, style: StrokeStyle(lineWidth: 1, dash: [2.5, 3.5]))
        }
    }
}
