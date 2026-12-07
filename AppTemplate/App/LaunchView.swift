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
    @State private var isPulsing = false

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).ignoresSafeArea()

            if let icon = UIImage(named: "icon") {
                Image(uiImage: icon)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 250, maxHeight: 250)
                    .scaleEffect(isPulsing ? 0.7 : 1)
                    .onAppear {
                        withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                            isPulsing = true
                        }
                    }
            } else {
                ProgressView()
            }
        }
    }
}
