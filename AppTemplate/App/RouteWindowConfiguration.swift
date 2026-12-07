import OSLog
import SwiftUI

@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate {
    fileprivate static var supportedOrientations = AppConfiguration.nativeOrientation

    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        Self.supportedOrientations
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting session: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        if #available(iOS 27.0, *), session.role == .windowApplication {
            configuration.delegateClass = AppWindowSceneDelegate.self
        }
        return configuration
    }
}

@available(iOS 27.0, *)
@MainActor
private final class AppWindowSceneDelegate: NSObject, UIWindowSceneDelegate {
    func supportedInterfaceOrientations(for windowScene: UIWindowScene) -> UIInterfaceOrientationMask {
        AppDelegate.supportedOrientations
    }
}

struct RouteWindowConfiguration: UIViewRepresentable {
    let route: LaunchRoute

    func makeUIView(context: Context) -> WindowObserver {
        WindowObserver()
    }

    func updateUIView(_ observer: WindowObserver, context: Context) {
        observer.route = route
    }

    final class WindowObserver: UIView {
        var route: LaunchRoute = .loading {
            didSet { applyConfiguration() }
        }

        private weak var configuredWindow: UIWindow?
        private let logger = Logger(subsystem: AppConfiguration.loggingSubsystem, category: "Orientation")

        override func didMoveToWindow() {
            super.didMoveToWindow()
            applyConfiguration()
        }

        private func applyConfiguration() {
            guard let window, let scene = window.windowScene else { return }

            let style: UIUserInterfaceStyle = switch route {
            case .native: .dark
            case .loading, .web: .unspecified
            }
            if window.overrideUserInterfaceStyle != style {
                window.overrideUserInterfaceStyle = style
            }

            let orientations = route.supportedOrientations
            guard configuredWindow !== window || AppDelegate.supportedOrientations != orientations else { return }

            configuredWindow = window
            AppDelegate.supportedOrientations = orientations
            window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()

            let current = scene.effectiveGeometry.interfaceOrientation
            let currentMask = UIInterfaceOrientationMask(rawValue: 1 << current.rawValue)
            guard !orientations.contains(currentMask) else { return }

            scene.requestGeometryUpdate(.iOS(interfaceOrientations: orientations)) { [logger] error in
                logger.debug("Orientation update rejected: \(error.localizedDescription, privacy: .private)")
            }
        }
    }
}
