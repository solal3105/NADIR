import SwiftUI

/// Un seul écran : la station passe d'état en état.
struct StationView: View {
    @Environment(StationModel.self) private var model

    var body: some View {
        ZStack {
            Theme.ink.ignoresSafeArea()

            switch model.phase {
            case .splash:
                SplashView()
            case .onboarding:
                OnboardingView()
            case .idle:
                IdleView()
            case .working:
                WorkingView()
            case .done:
                DoneView()
            case .error(let error):
                ErrorView(error: error)
            }
        }
    }
}

#Preview {
    StationView()
        .environment(StationModel())
}
