import SwiftUI

/// Texte « heat » : Space Grotesk serrée, remplie du dégradé chaud → froid
/// et recouverte de grain (blend overlay à 0,72) — le traitement du 04:17.
struct HeatText: View {
    let text: String
    var size: CGFloat = 124

    var body: some View {
        styledText
            .foregroundStyle(Theme.heatGradient)
            .overlay {
                NoiseTexture.image
                    .resizable(resizingMode: .tile)
                    .opacity(0.72)
                    .blendMode(.overlay)
                    .mask(styledText)
            }
            .compositingGroup()
    }

    private var styledText: some View {
        Text(text)
            .font(Theme.grotesk(size))
            .tracking(-5 * size / 124)   // −5 pt à 124, proportionnel ailleurs
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

#Preview {
    VStack(alignment: .leading) {
        HeatText(text: "04:17")
        HeatText(text: "NADIR", size: 72)
    }
    .padding(32)
    .background(Theme.ink)
}
