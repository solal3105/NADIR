import SwiftUI

/// Séparateur 1 pt des en-têtes d'écran.
struct Hairline: View {
    var color: Color = Theme.hairline

    var body: some View {
        Rectangle().fill(color).frame(height: 1)
    }
}

/// Libellé de section mono, majuscules espacées (« CALCUL EN COURS », …).
struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(Theme.mono(12))
            .tracking(12 * 0.28)
            .foregroundStyle(Theme.dim)
    }
}

/// Bouton principal : bloc papier plein, texte encre, enfoncement de 3 pt (design `style-active`).
struct CTAButtonStyle: ButtonStyle {
    var height: CGFloat = 92

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(Theme.paper)
            .offset(y: configuration.isPressed ? 3 : 0)
    }
}

/// Curseur terminal qui clignote (9×15, pas à pas comme `step-end`).
struct BlinkingCaret: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { context in
            let on = Int(context.date.timeIntervalSinceReferenceDate * 2) % 2 == 0
            Rectangle()
                .fill(Theme.dim)
                .frame(width: 9, height: 15)
                .opacity(on ? 1 : 0)
        }
    }
}

/// Progression par segments : 12 cases, remplies une à une.
struct SegmentedProgress: View {
    let filled: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<12, id: \.self) { index in
                Rectangle()
                    .fill(index < filled ? Theme.paper : .clear)
                    .border(Theme.segmentBorder, width: 1)
            }
        }
        .frame(height: 14)
    }
}
