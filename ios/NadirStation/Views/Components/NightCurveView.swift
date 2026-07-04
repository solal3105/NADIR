import SwiftUI

/// La courbe de la nuit, tracée une fois : grille, tracé animé,
/// repère pointillé et point du minimum. Géométrie du design : 345 × 158.
struct NightCurveView: View {
    let plan: AlarmPlan

    @State private var drawn = false

    private static let designSize = CGSize(width: 345, height: 158)

    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width / Self.designSize.width
            ZStack(alignment: .topLeading) {
                grid(s)
                markerLine(s)
                Polyline(points: plan.curve.map(\.cgPoint), scale: s)
                    .trim(from: 0, to: drawn ? 1 : 0)
                    .stroke(Theme.paper, lineWidth: 2.5 * s)
                dot(s)
                minLabel(s)
                hourLabels(s)
            }
        }
        .aspectRatio(Self.designSize.width / Self.designSize.height, contentMode: .fit)
        .onAppear {
            drawn = false
            withAnimation(.easeInOut(duration: 1.15).delay(0.1)) { drawn = true }
        }
    }

    // MARK: Couches

    private func grid(_ s: CGFloat) -> some View {
        Path { path in
            for y in [24.0, 64, 104, 140] {
                path.move(to: CGPoint(x: 20 * s, y: y * s))
                path.addLine(to: CGPoint(x: 332 * s, y: y * s))
            }
        }
        .stroke(Theme.gridLine, lineWidth: 1)
    }

    private func markerLine(_ s: CGFloat) -> some View {
        Path { path in
            path.move(to: CGPoint(x: plan.minPoint.x * s, y: 24 * s))
            path.addLine(to: CGPoint(x: plan.minPoint.x * s, y: plan.minPoint.y * s))
        }
        .stroke(Theme.paper, style: StrokeStyle(lineWidth: 1, dash: [3 * s, 4 * s]))
    }

    private func dot(_ s: CGFloat) -> some View {
        Circle()
            .fill(Theme.ink)
            .stroke(Theme.paper, lineWidth: 2.5 * s)
            .frame(width: 11 * s, height: 11 * s)
            .position(x: plan.minPoint.x * s, y: plan.minPoint.y * s)
    }

    /// « 04:17 · 11° » — à droite du repère, ou calé à sa gauche près du bord.
    private func minLabel(_ s: CGFloat) -> some View {
        let size = 13 * s
        let top = 34 * s - ascender(name: "SpaceMono-Bold", size: size)
        let text = Text(plan.label)
            .font(Theme.mono(size, bold: true))
            .foregroundStyle(Theme.paper)
            .fixedSize()

        return Group {
            if plan.minPoint.x > 245 {
                text.frame(width: (plan.minPoint.x - 8) * s, alignment: .trailing)
            } else {
                text.offset(x: (plan.minPoint.x + 8) * s)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .offset(y: top)
    }

    private func hourLabels(_ s: CGFloat) -> some View {
        let size = 11 * s
        let top = 154 * s - ascender(name: "SpaceMono-Regular", size: size)
        return ZStack(alignment: .topLeading) {
            ForEach(plan.xLabels, id: \.x) { label in
                Text(label.text)
                    .font(Theme.mono(size))
                    .foregroundStyle(Theme.dim)
                    .fixedSize()
                    .offset(x: label.x * s, y: top)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func ascender(name: String, size: CGFloat) -> CGFloat {
        UIFont(name: name, size: size)?.ascender ?? size * 0.8
    }
}

private struct Polyline: Shape {
    let points: [CGPoint]
    let scale: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: CGPoint(x: first.x * scale, y: first.y * scale))
        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: point.x * scale, y: point.y * scale))
        }
        return path
    }
}

#Preview {
    NightCurveView(plan: .demo)
        .frame(width: 345)
        .padding(24)
        .background(Theme.ink)
}
