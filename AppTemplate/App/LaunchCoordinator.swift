import SwiftUI

enum LaunchRoute {
    case loading
    case native

    var supportedOrientations: UIInterfaceOrientationMask {
        switch self {
        case .loading, .native: AppConfiguration.nativeOrientation
        }
    }
}


