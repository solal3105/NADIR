import SwiftUI

/// Logo + identité, 1,7 s (ou un tap pour passer).
struct SplashView: View {
    @Environment(StationModel.self) private var model

    @State private var logoVisible = false
    @State private var titleVisible = false

    var body: some View {
        VStack(spacing: 36) {
            Image("NadirLogo")
                .resizable()
                .frame(width: 132, height: 132)
                .opacity(logoVisible ? 1 : 0)

            VStack(spacing: 8) {
                Text("NADIR")
                    .font(Theme.grotesk(34))
                    .tracking(34 * 0.02)
                    .foregroundStyle(Theme.paper)
                Text("STATION")
                    .font(Theme.mono(11))
                    .tracking(11 * 0.34)
                    .foregroundStyle(Theme.dim)
            }
            .opacity(titleVisible ? 1 : 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.ink)
        .contentShape(Rectangle())
        .onTapGesture { model.enter() }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) { logoVisible = true }
            withAnimation(.easeOut(duration: 0.6).delay(0.15)) { titleVisible = true }
        }
        .task {
            try? await Task.sleep(for: .seconds(1.7))
            model.enter()
        }
    }
}

#Preview {
    SplashView()
        .environment(StationModel())
}
