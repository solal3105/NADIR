import SwiftUI

@main
struct NadirApp: App {
    @State private var model = StationModel()

    var body: some Scene {
        WindowGroup {
            StationView()
                .environment(model)
                .preferredColorScheme(.dark)
            #if DEBUG
                .onAppear {
                    model.applyLaunchArguments()
                    WidgetSnapshots.renderIfRequested()
                    ScreenSnapshots.renderIfRequested()
                }
            #endif
        }
    }
}
