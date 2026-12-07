import AVFoundation
import SwiftUI

struct QRCameraView: UIViewRepresentable {
    let active: Bool
    let onCode: (String) -> Void
    let onFailure: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = context.coordinator.session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onCode = onCode
        coordinator.onFailure = onFailure
        coordinator.setActive(active)
    }

    static func dismantleUIView(_ view: PreviewView, coordinator: Coordinator) {
        coordinator.setActive(false)
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    final class Coordinator: NSObject, AVCaptureMetadataOutputObjectsDelegate {
        let session = AVCaptureSession()
        var onCode: ((String) -> Void)?
        var onFailure: (() -> Void)?

        private let queue = DispatchQueue(label: "com.voltclub.qr.capture")
        private var configured = false
        private var active = false
        private var last: (code: String, time: TimeInterval)?

        func setActive(_ active: Bool) {
            guard self.active != active else { return }
            self.active = active
            queue.async { [self] in
                if active {
                    guard configureIfNeeded() else {
                        DispatchQueue.main.async { [weak self] in
                            guard let self, self.active else { return }
                            self.onFailure?()
                        }
                        return
                    }
                    if !session.isRunning { session.startRunning() }
                    if !session.isRunning {
                        DispatchQueue.main.async { [weak self] in
                            guard let self, self.active else { return }
                            self.onFailure?()
                        }
                    }
                } else if session.isRunning {
                    session.stopRunning()
                }
            }
        }

        private func configureIfNeeded() -> Bool {
            if configured { return true }
            guard let device = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input) else { return false }

            session.beginConfiguration()
            defer { session.commitConfiguration() }
            session.addInput(input)
            let output = AVCaptureMetadataOutput()
            guard session.canAddOutput(output) else {
                session.removeInput(input)
                return false
            }
            session.addOutput(output)
            guard output.availableMetadataObjectTypes.contains(.qr) else {
                session.removeOutput(output)
                session.removeInput(input)
                return false
            }
            output.setMetadataObjectsDelegate(self, queue: .main)
            output.metadataObjectTypes = [.qr]
            configured = true
            return true
        }

        func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject],
                            from connection: AVCaptureConnection) {
            guard active, let code = (objects.first as? AVMetadataMachineReadableCodeObject)?.stringValue else { return }
            let now = ProcessInfo.processInfo.systemUptime
            if let last, last.code == code, now - last.time < 4 { return }
            last = (code, now)
            onCode?(code)
        }
    }
}
