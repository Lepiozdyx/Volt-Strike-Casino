import AVFoundation
import SwiftUI

struct Viewfinder: View {
    let active: Bool
    let onCode: (String) -> Void

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @State private var status = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var requesting = false
    @State private var cameraFailed = false
    @State private var attempt = 0
    @State private var sweep = false

    private var hasCamera: Bool { AVCaptureDevice.default(for: .video) != nil }
    private var canScan: Bool { hasCamera && status == .authorized && !cameraFailed }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        ZStack {
            shape.fill(Volt.ink)
            if canScan {
                QRCameraView(active: active && scenePhase == .active, onCode: onCode) {
                    cameraFailed = true
                }
                .id(attempt)
                .clipShape(shape)
            } else {
                fallback
            }
            GeometryReader { geometry in
                let side = min(geometry.size.width, geometry.size.height) * 0.62
                ZStack {
                    Brackets()
                        .stroke(Volt.goldGradient, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: side, height: side)
                    if canScan && active {
                        Rectangle()
                            .fill(LinearGradient(colors: [.clear, Volt.gold.opacity(0.9), .clear],
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(width: side - 16, height: 1.5)
                            .shadow(color: Volt.gold, radius: 6)
                            .offset(y: sweep ? side / 2 - 10 : -side / 2 + 10)
                            .onAppear {
                                sweep = false
                                withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { sweep = true }
                            }
                    }
                }
                .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
            }
            .allowsHitTesting(false)
        }
        .overlay(shape.strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75).allowsHitTesting(false))
        .onAppear(perform: refreshAuthorization)
        .onChange(of: active) { _, active in if active { refreshAuthorization() } }
        .onChange(of: scenePhase) { _, phase in if phase == .active { refreshAuthorization() } }
    }

    private var fallback: some View {
        VStack(spacing: 10) {
            Image(systemName: hasCamera ? "camera.fill" : "qrcode.viewfinder")
                .font(.system(size: 38, weight: .light))
                .foregroundStyle(Volt.goldGradient)
            Text(message)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Volt.text2)
                .multilineTextAlignment(.center)
            if hasCamera {
                switch status {
                case .notDetermined:
                    Button("Continue", action: requestCamera)
                        .buttonStyle(PrimaryButtonStyle(compact: true))
                        .disabled(requesting)
                case .denied:
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .fixedSize(horizontal: true, vertical: false)
                case .authorized where cameraFailed:
                    Button("Retry") {
                        attempt += 1
                        cameraFailed = false
                    }
                    .buttonStyle(PrimaryButtonStyle(compact: true))
                default:
                    EmptyView()
                }
            }
        }
        .padding(30)
    }

    private var message: String {
        guard hasCamera else { return "Camera isn't available on this device" }
        switch status {
        case .notDetermined: return "The camera scans machine and receipt QR codes."
        case .denied: return "Camera access is off. You can enable it in Settings."
        case .restricted: return "Camera access is restricted on this device."
        case .authorized: return "The camera couldn't start."
        @unknown default: return "Camera access is unavailable."
        }
    }

    private func refreshAuthorization() {
        status = AVCaptureDevice.authorizationStatus(for: .video)
    }

    private func requestCamera() {
        guard !requesting, status == .notDetermined else { return }
        requesting = true
        Task {
            _ = await AVCaptureDevice.requestAccess(for: .video)
            refreshAuthorization()
            requesting = false
        }
    }
}

private struct Brackets: Shape {
    func path(in rect: CGRect) -> Path {
        let length = rect.width * 0.18
        var path = Path()
        for (x, y, dx, dy) in [(rect.minX, rect.minY, 1.0, 1.0), (rect.maxX, rect.minY, -1.0, 1.0),
                               (rect.minX, rect.maxY, 1.0, -1.0), (rect.maxX, rect.maxY, -1.0, -1.0)] {
            path.move(to: CGPoint(x: x, y: y + dy * length))
            path.addLine(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x + dx * length, y: y))
        }
        return path
    }
}
