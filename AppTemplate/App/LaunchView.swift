import SwiftUI

struct LaunchView: View {
    let route: LaunchRoute

    var body: some View {
        Group {
            switch route {
            case .loading:
                LoadingView()
            case .native:
                VoltClubApp()
            case .web(let url):
                ZStack {
                    Color.black.ignoresSafeArea()
                    WebView(url: url)
                }
            }
        }
        .background {
            RouteWindowConfiguration(route: route)
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
        }
    }
}

private struct LoadingView: View {
    @State private var lightningStart = Date.now

    var body: some View {
        ZStack {
            VoltAuthBackground(lightningStart: lightningStart)

            VStack(spacing: 24) {
                VoltLogo(size: 152)

                VStack(spacing: 14) {
                    Text("Please wait")
                        .font(.system(size: 30, weight: .semibold, design: .serif))
                        .tracking(0.8)
                        .foregroundStyle(.white)

                    ProgressView()
                        .tint(Volt.gold)
                }
            }
            .padding(.horizontal, 24)
        }
        .preferredColorScheme(.dark)
    }
}
