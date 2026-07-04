#if DEBUG
import SwiftUI

/// Harnais de vérification visuelle : `-renderScreens` écrit dans Documents
/// l'écran résultat armé/désarmé (levier vert/rouge) et la confirmation.
@MainActor
enum ScreenSnapshots {

    static func renderIfRequested() {
        guard ProcessInfo.processInfo.arguments.contains("-renderScreens") else { return }
        let size = CGSize(width: 393, height: 852)

        let armed = StationModel()
        armed.demoDone(already: false)
        snap(DoneView(snapshotLeverOn: true).environment(armed), size: size, name: "done-armed")

        let consult = StationModel()
        consult.demoDone(already: false, armed: false)
        snap(DoneView().environment(consult), size: size, name: "done-consult")

        snap(
            DoneView(snapshotLeverOn: true, snapshotConfirmation: true).environment(armed),
            size: size,
            name: "done-confirmation"
        )
    }

    private static func snap(_ content: some View, size: CGSize, name: String) {
        let view = ZStack { Theme.ink; content }
            .frame(width: size.width, height: size.height)

        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        guard
            let image = renderer.uiImage,
            let data = image.pngData(),
            let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        else { return }
        try? data.write(to: documents.appendingPathComponent("\(name).png"))
    }
}

/// Harnais de vérification visuelle : `-renderWidget` au lancement écrit
/// les rendus du widget dans Documents (petits, moyen, en veille).
@MainActor
enum WidgetSnapshots {

    static func renderIfRequested() {
        guard ProcessInfo.processInfo.arguments.contains("-renderWidget") else { return }
        snap(plan: .demo, layout: .small, size: CGSize(width: 158, height: 158), name: "widget-small")
        snap(plan: .demo, layout: .medium, size: CGSize(width: 338, height: 158), name: "widget-medium")
        snap(plan: nil, layout: .medium, size: CGSize(width: 338, height: 158), name: "widget-medium-empty")
        snap(plan: nil, layout: .small, size: CGSize(width: 158, height: 158), name: "widget-small-empty")
    }

    private static func snap(
        plan: AlarmPlan?,
        layout: ColdestPointView.Layout,
        size: CGSize,
        name: String
    ) {
        let view = ColdestPointView(plan: plan, layout: layout)
            .padding(16)
            .frame(width: size.width, height: size.height)
            .background(Theme.ink)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        guard
            let image = renderer.uiImage,
            let data = image.pngData(),
            let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        else { return }
        try? data.write(to: documents.appendingPathComponent("\(name).png"))
    }
}
#endif
