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

