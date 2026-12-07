import SwiftUI

/// Lets a small region of a vertical scroll view claim a specific pan without covering its buttons.
struct ScrollContentPan: UIViewRepresentable {
    enum Direction { case horizontal, any }
    enum Event {
        case changed(start: CGPoint, location: CGPoint, translation: CGPoint)
        case ended(translation: CGPoint, velocity: CGPoint)
        case cancelled
    }

    let direction: Direction
    var enabled = true
    let onEvent: (Event) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(configuration: self) }

    func makeUIView(context: Context) -> GestureRegion {
        let region = GestureRegion()
        region.isUserInteractionEnabled = false
        region.coordinator = context.coordinator
        return region
    }

    func updateUIView(_ region: GestureRegion, context: Context) {
        context.coordinator.configuration = self
        context.coordinator.attach(to: region)
    }

    static func dismantleUIView(_ region: GestureRegion, coordinator: Coordinator) {
        coordinator.disconnect()
    }

    final class GestureRegion: UIView {
        weak var coordinator: Coordinator?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window == nil { coordinator?.disconnect() }
            else { coordinator?.attach(to: self) }
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var configuration: ScrollContentPan
        private weak var region: GestureRegion?
        private weak var scrollView: UIScrollView?
        private var touchStart: CGPoint?
        private lazy var pan: UIPanGestureRecognizer = {
            let pan = UIPanGestureRecognizer(target: self, action: #selector(handle(_:)))
            pan.maximumNumberOfTouches = 1
            pan.delegate = self
            return pan
        }()

        init(configuration: ScrollContentPan) { self.configuration = configuration }

        func attach(to region: GestureRegion) {
            self.region = region
            guard region.window != nil else { return }
            var ancestor = region.superview
            while let candidate = ancestor, !(candidate is UIScrollView) {
                ancestor = candidate.superview
            }
            if let scroll = ancestor as? UIScrollView, scrollView !== scroll {
                disconnect()
                scroll.addGestureRecognizer(pan)
                scrollView = scroll
            }
            if pan.isEnabled != configuration.enabled { pan.isEnabled = configuration.enabled }
        }

        func disconnect() {
            scrollView?.removeGestureRecognizer(pan)
            scrollView = nil
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard configuration.enabled, let region, region.window != nil else { return false }
            let location = touch.location(in: region)
            guard region.bounds.contains(location) else { return false }
            if pan.state == .possible { touchStart = location }
            return true
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard configuration.direction == .horizontal else { return true }
            guard let region, let touchStart else { return false }
            let location = pan.location(in: region)
            return abs(location.x - touchStart.x) > abs(location.y - touchStart.y) * 1.15
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            otherGestureRecognizer === scrollView?.panGestureRecognizer
        }

        @objc private func handle(_ pan: UIPanGestureRecognizer) {
            guard let region, let touchStart else { return }
            let location = pan.location(in: region)
            // A pan can recognize on the last touch sample, with UIKit still reporting zero translation.
            let translation = CGPoint(x: location.x - touchStart.x, y: location.y - touchStart.y)
            switch pan.state {
            case .began, .changed:
                configuration.onEvent(.changed(start: touchStart, location: location, translation: translation))
            case .ended:
                if configuration.direction == .any {
                    configuration.onEvent(.changed(start: touchStart, location: location, translation: translation))
                }
                configuration.onEvent(.ended(translation: translation, velocity: pan.velocity(in: region)))
                self.touchStart = nil
            case .cancelled, .failed:
                configuration.onEvent(.cancelled)
                self.touchStart = nil
            default:
                break
            }
        }
    }
}
