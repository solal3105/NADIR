import SwiftUI

/// CALCUL EN COURS — journal terminal ligne à ligne, coordonnées,
/// progression par segments et curseur qui clignote.
struct WorkingView: View {
    @Environment(StationModel.self) private var model

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 16) {
                SectionLabel(text: "CALCUL EN COURS")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Hairline()
            }
            .padding(.horizontal, 32)
            .padding(.top, 38)

            Text("⌖ \(model.coordsText)")
                .font(Theme.mono(15))
                .tracking(15 * 0.06)
                .foregroundStyle(Theme.paper)
                .frame(maxWidth: .infinity, minHeight: 24, alignment: .leading)
                .padding(.horizontal, 32)
                .padding(.top, 30)

            VStack(spacing: 0) {
                ForEach(model.logs) { row in
                    HStack {
                        Text(row.text)
                        Spacer()
                        Text(row.mark)
                            .frame(minWidth: 20, alignment: .trailing)
                    }
                    .font(Theme.mono(16))
                    .foregroundStyle(Theme.paper)
                    .padding(.vertical, 15)
                    .overlay(alignment: .bottom) { Hairline(color: Theme.hairlineSoft) }
                }
            }
            .padding(.horizontal, 32)
            .padding(.top, 15)

            Spacer(minLength: 24)

            VStack(alignment: .leading, spacing: 14) {
                SegmentedProgress(filled: model.segmentsFilled)
                HStack(spacing: 8) {
                    Text("LECTURE DE LA PRÉVISION DE LA NUIT")
                        .font(Theme.mono(12))
                        .tracking(12 * 0.14)
                        .foregroundStyle(Theme.dim)
                    BlinkingCaret()
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 36)
        }
    }
}

#Preview {
    ZStack {
        Theme.ink.ignoresSafeArea()
        WorkingView()
    }
    .environment(StationModel())
    .preferredColorScheme(.dark)
}
