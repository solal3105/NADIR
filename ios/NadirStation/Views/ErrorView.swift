import SwiftUI

/// ERREUR — le point d'exclamation encadré, la cause, l'état des étapes.
struct ErrorView: View {
    @Environment(StationModel.self) private var model
    let error: StationError

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 16) {
                SectionLabel(text: "ERREUR")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Hairline()
            }
            .padding(.horizontal, 32)
            .padding(.top, 38)

            Spacer(minLength: 24)

            VStack(alignment: .leading, spacing: 28) {
                Text("!")
                    .font(Theme.grotesk(90))
                    .tracking(90 * -0.03)
                    .foregroundStyle(Theme.paper)
                    .frame(height: 90 * 0.9)   // line-height 0.9 du design
                    .padding(.vertical, 22)
                    .padding(.horizontal, 24)
                    .border(Theme.paper, width: 3)

                StackedHeadline(
                    lines: error.titleLines,
                    size: 38,
                    lineHeightMultiple: 1.05
                )

                Text(error.message)
                    .font(Theme.mono(14))
                    .lineSpacing(Theme.lineSpacing(size: 14, multiple: 1.75))
                    .foregroundStyle(Theme.warmGray)
                    .frame(maxWidth: 300, alignment: .leading)

                Text(error.checklist)
                    .font(Theme.mono(12))
                    .tracking(12 * 0.14)
                    .lineSpacing(Theme.lineSpacing(size: 12, multiple: 1.9))
                    .foregroundStyle(Theme.dim)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 32)

            Spacer(minLength: 24)

            Button { model.scan() } label: {
                Text("RÉESSAYER")
                    .font(Theme.grotesk(22))
                    .tracking(22 * 0.12)
            }
            .buttonStyle(CTAButtonStyle(height: 88))
            .padding(.horizontal, 32)
            .padding(.bottom, 20)
        }
    }
}

#Preview {
    ZStack {
        Theme.ink.ignoresSafeArea()
        ErrorView(error: .weather)
    }
    .environment(StationModel())
    .preferredColorScheme(.dark)
}
