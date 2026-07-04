import SwiftUI

/// Levier OFF / ON : cadre papier de 2 pt, moitiés éteintes,
/// bloc qui glisse d'un côté à l'autre (0,5 s, courbe du design).
/// Le bloc dit l'état réel par sa couleur : vert = alarme posée, rouge = aucune.
struct LeverToggle: View {
    let isOn: Bool
    let action: () -> Void

    private let height: CGFloat = 88
    private let inset: CGFloat = 4   // bordure 2 + jour 2

    var body: some View {
        GeometryReader { geo in
            let knobWidth = (geo.size.width - inset * 2) / 2
            ZStack(alignment: .topLeading) {
                HStack(spacing: 0) {
                    half("OFF")
                    half("ON")
                }
                Rectangle()
                    .fill(isOn ? Theme.armed : Theme.disarmed)
                    .frame(width: knobWidth, height: geo.size.height - inset * 2)
                    .overlay {
                        Text(isOn ? "ON" : "OFF")
                            .font(Theme.grotesk(22))
                            .tracking(2.2)
                            .foregroundStyle(Theme.ink)
                    }
                    .offset(x: inset + (isOn ? knobWidth : 0), y: inset)
                    .animation(.timingCurve(0.2, 0.85, 0.2, 1, duration: 0.5), value: isOn)
            }
            .border(Theme.paper, width: 2)
        }
        .frame(height: height)
        .contentShape(Rectangle())
        .onTapGesture(perform: action)
    }

    private func half(_ label: String) -> some View {
        Text(label)
            .font(Theme.grotesk(22))
            .tracking(2.2)
            .foregroundStyle(Theme.leverOff)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    struct Demo: View {
        @State var on = false
        var body: some View {
            LeverToggle(isOn: on) { on.toggle() }
                .padding(32)
                .background(Theme.ink)
        }
    }
    return Demo()
}
