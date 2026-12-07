import SwiftUI

/// Fullscreen, non-playable showcase of a machine. Used for screenshots.
struct MachinePreviewView: View {
    @Environment(\.dismiss) private var dismiss
    let slot: Slot

    @State private var chrome = true
    @State private var spin = false
    @State private var dropped = false
    @State private var pulse = false
    @State private var grand: Double = 0
    @State private var major: Double = 0
    @State private var minor: Double = 0
    @State private var mini: Double = 0

    private var grid: [[String]] {
        var rng = SeededRandom(string: slot.id)
        return (0..<slot.reels).map { _ in (0..<slot.rows).map { _ in slot.symbols[rng.int(slot.symbols.count)] } }
    }
    private var winRow: Int { slot.rows / 2 }

    var body: some View {
        GeometryReader { g in
            ZStack {
                LinearGradient(colors: [Volt.deep, Volt.navy, Volt.ink], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                Rays(count: 36, color: Volt.electric.opacity(0.07))
                    .frame(width: g.size.height * 1.4, height: g.size.height * 1.4)
                    .rotationEffect(.degrees(spin ? 360 : 0))
                    .position(x: g.size.width / 2, y: g.size.height * 0.32)
                HStack {
                    LightningFlash(period: 5, offset: 0).frame(width: 60, height: 200)
                    Spacer()
                    LightningFlash(period: 6.5, offset: 2.4).frame(width: 60, height: 230)
                }
                .frame(maxHeight: .infinity, alignment: .top)
                .padding(.top, 70)
                .opacity(0.7)

                VStack(spacing: 16) {
                    jackpots
                    SlotCover(slot: slot)
                        .frame(height: g.size.height * 0.24)
                        .aspectRatio(1, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Volt.goldGradient, lineWidth: 2))
                        .shadow(color: Volt.electric.opacity(0.6), radius: 24)
                    reels(width: g.size.width - 32)
                    infoBar
                }
                .padding(.horizontal, 16)
                .padding(.top, 54)
                .frame(maxHeight: .infinity, alignment: .top)

                if chrome {
                    VStack {
                        HStack {
                            Spacer()
                            Button { dismiss() } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 38, height: 38)
                                    .background(Circle().fill(.ultraThinMaterial))
                            }
                        }
                        Spacer()
                        Text("Preview only · not playable · tap to hide controls")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Volt.text2)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Capsule().fill(.ultraThinMaterial))
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 20)
                    .transition(.opacity)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(.easeInOut(duration: 0.25)) { chrome.toggle() } }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onAppear(perform: start)
        .task { await tick() }
    }

    private var jackpots: some View {
        VStack(spacing: 8) {
            VStack(spacing: 2) {
                Text("GRAND")
                    .font(.system(size: 12, weight: .heavy)).tracking(3)
                    .foregroundStyle(Volt.cyan)
                Text(Fmt.money(grand))
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundStyle(Volt.goldGradient)
                    .contentTransition(.numericText(value: grand))
                    .monospacedDigit()
                    .shadow(color: Volt.gold.opacity(0.5), radius: 10)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 18).fill(Volt.ink.opacity(0.6)))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Volt.goldGradient, lineWidth: 1.5))
            .shimmer()

            HStack(spacing: 8) {
                jp("MAJOR", major, Volt.electric)
                jp("MINOR", minor, Volt.cyan)
                jp("MINI", mini, Volt.green)
            }
        }
    }

    private func jp(_ title: String, _ value: Double, _ tint: Color) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.system(size: 10, weight: .heavy)).tracking(2).foregroundStyle(tint)
            Text(Fmt.money(value))
                .font(.system(size: 15, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText(value: value))
                .monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 14).fill(Volt.ink.opacity(0.6)))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(tint.opacity(0.5), lineWidth: 1))
    }

    private static let chrome = LinearGradient(
        colors: [Color(hex: 0xF4F7FB), Color(hex: 0x9AA6B8), Color(hex: 0xE3E8EF), Color(hex: 0x6F7B8E), Color(hex: 0xD5DBE4)],
        startPoint: .top, endPoint: .bottom)

    /// Bright blue reel strip, darker in the middle like a lit cabinet.
    private static func reelFill(center: Bool) -> LinearGradient {
        let edge = Color(hex: center ? 0x1D4FC4 : 0x2F6BF0)
        let mid = Color(hex: center ? 0x0C2A86 : 0x1542B8)
        return LinearGradient(colors: [edge, mid, mid, edge], startPoint: .top, endPoint: .bottom)
    }

    private func reels(width: CGFloat) -> some View {
        let cols = grid
        let inner = width - 16
        let colW = inner / CGFloat(slot.reels)
        let cell = min(colW, 92)
        return HStack(spacing: 0) {
            ForEach(0..<cols.count, id: \.self) { c in
                VStack(spacing: 0) {
                    ForEach(0..<cols[c].count, id: \.self) { r in
                        let win = r == winRow
                        SymbolGlyph(symbol: cols[c][r], size: cell * 1.12)
                            .frame(width: colW, height: cell)
                            .scaleEffect(win && pulse ? 1.08 : 1)
                            .shadow(color: win && pulse ? Volt.goldLight.opacity(0.9) : .black.opacity(0.35),
                                    radius: win && pulse ? 12 : 4, y: win && pulse ? 0 : 3)
                    }
                }
                .padding(.vertical, 6)
                .frame(width: colW)
                .background(Self.reelFill(center: c == cols.count / 2))
                .overlay(alignment: .trailing) {
                    if c < cols.count - 1 {
                        Rectangle().fill(Self.chrome).frame(width: 2.5)
                            .shadow(color: .black.opacity(0.5), radius: 2)
                    }
                }
                .offset(y: dropped ? 0 : -500)
                .opacity(dropped ? 1 : 0)
                .animation(.spring(response: 0.7, dampingFraction: 0.68).delay(0.25 + Double(c) * 0.12), value: dropped)
            }
        }
        .overlay {
            // Soft top/bottom shading so symbols look like they sit on a curved reel.
            LinearGradient(colors: [.black.opacity(0.35), .clear, .clear, .black.opacity(0.35)], startPoint: .top, endPoint: .bottom)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(6)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(hex: 0x0A1A4A)))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Self.chrome, lineWidth: 5))
        .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(Color.black.opacity(0.5), lineWidth: 1).padding(5))
        .shadow(color: Volt.electric.opacity(0.55), radius: 18)
    }

    private var infoBar: some View {
        HStack(spacing: 0) {
            info("RTP", String(format: "%.1f%%", slot.rtp))
            info("VOLATILITY", slot.volatility.title)
            info("MAX WIN", "x\(Fmt.grouped(slot.maxWin))")
        }
        .padding(.vertical, 10)
        .background(Capsule().fill(Volt.ink.opacity(0.6)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.1)))
    }

    private func info(_ t: String, _ v: String) -> some View {
        VStack(spacing: 2) {
            Text(v).font(.system(.subheadline, design: .rounded).weight(.black)).foregroundStyle(.white)
            Text(t).font(.system(size: 9, weight: .heavy)).tracking(1.4).foregroundStyle(Volt.text3)
        }
        .frame(maxWidth: .infinity)
    }

    private func start() {
        withAnimation(.linear(duration: 60).repeatForever(autoreverses: false)) { spin = true }
        dropped = true
        withAnimation(.easeOut(duration: 1.4)) {
            grand = Double(slot.grandJackpot)
            major = Double(slot.majorJackpot)
            minor = Double(slot.minorJackpot)
            mini = Double(slot.miniJackpot)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { pulse = true }
        }
    }

    private func tick() async {
        try? await Task.sleep(for: .seconds(1.6))
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1.1))
            withAnimation(.snappy) {
                grand += Double(Int.random(in: 3...27)) + 0.01 * Double(Int.random(in: 0...99))
                mini += 0.01 * Double(Int.random(in: 1...9))
            }
        }
    }
}
