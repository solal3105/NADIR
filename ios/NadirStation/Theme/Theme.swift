import SwiftUI

/// Jetons de design — valeurs exactes de NADIR.dc.html.
enum Theme {

    // MARK: Couleurs

    static let ink = Color(hex: 0x0B0B0C)          // fond
    static let paper = Color(hex: 0xF4F4F2)        // encre claire
    static let dim = Color(hex: 0x6E6E6E)          // libellés secondaires
    static let mid = Color(hex: 0x8A8A88)          // notes de bas d'écran
    static let warmGray = Color(hex: 0x9A9A98)     // paragraphes
    static let leverOff = Color(hex: 0x4B4A45)     // OFF/ON éteints du levier
    static let armed = Color(hex: 0x4C9E66)        // levier ON — alarme réellement posée
    static let disarmed = Color(hex: 0xBE4A2F)     // levier OFF — aucune alarme cette nuit

    static let hairline = Color.white.opacity(0.16)      // séparateurs d'en-tête
    static let hairlineSoft = Color.white.opacity(0.10)  // lignes du journal
    static let hairlineRow = Color.white.opacity(0.14)   // lignes LIEU/SONNERIE
    static let gridLine = Color.white.opacity(0.12)      // grille de la courbe
    static let segmentBorder = Color.white.opacity(0.25) // contour des segments

    /// Dégradé « heat » du point le plus froid (chaud → froid).
    static let heatGradient = LinearGradient(
        stops: [
            .init(color: Color(hex: 0xEEB85A), location: 0.00),
            .init(color: Color(hex: 0xD76A3C), location: 0.26),
            .init(color: Color(hex: 0x9A6A8F), location: 0.50),
            .init(color: Color(hex: 0x4F77C0), location: 0.74),
            .init(color: Color(hex: 0x8FC9E8), location: 1.00),
        ],
        startPoint: .init(x: 0, y: 0),
        endPoint: .init(x: 1, y: 0.34)
    )

    // MARK: Polices

    static func grotesk(_ size: CGFloat, _ weight: GroteskWeight = .bold) -> Font {
        .custom(weight.postScriptName, fixedSize: size)
    }

    static func mono(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "SpaceMono-Bold" : "SpaceMono-Regular", fixedSize: size)
    }

    enum GroteskWeight {
        case regular, medium, bold

        var postScriptName: String {
            switch self {
            case .regular: "SpaceGrotesk-Regular"
            case .medium: "SpaceGrotesk-Medium"
            case .bold: "SpaceGrotesk-Bold"
            }
        }
    }

    /// Interligne CSS (`line-height: multiple`) → `lineSpacing` SwiftUI.
    static func lineSpacing(size: CGFloat, multiple: CGFloat, mono: Bool = true) -> CGFloat {
        let name = mono ? "SpaceMono-Regular" : "SpaceGrotesk-Bold"
        let natural = UIFont(name: name, size: size)?.lineHeight ?? size * 1.3
        return max(0, size * multiple - natural)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Titre serré multi-lignes (`line-height` < naturel, ex. héros à 0.98).
struct StackedHeadline: View {
    let lines: [String]
    let size: CGFloat
    var lineHeightMultiple: CGFloat = 1
    var trackingEm: CGFloat = 0

    var body: some View {
        let natural = UIFont(name: "SpaceGrotesk-Bold", size: size)?.lineHeight ?? size * 1.3
        VStack(alignment: .leading, spacing: size * lineHeightMultiple - natural) {
            ForEach(lines, id: \.self, content: Text.init)
        }
        .font(Theme.grotesk(size))
        .tracking(size * trackingEm)
        .foregroundStyle(Theme.paper)
    }
}
