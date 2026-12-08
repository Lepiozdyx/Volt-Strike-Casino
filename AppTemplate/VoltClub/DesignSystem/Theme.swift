import SwiftUI

// MARK: - Palette

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

enum Volt {
    static let ink = Color(hex: 0x040817)
    static let navy = Color(hex: 0x081333)
    static let deep = Color(hex: 0x0E2260)
    static let panel = Color(hex: 0x0C1A42)
    static let electric = Color(hex: 0x2F8CFF)
    static let cyan = Color(hex: 0x62E3FF)
    static let gold = Color(hex: 0xFFC83D)
    static let goldLight = Color(hex: 0xFFE9A3)
    static let goldDeep = Color(hex: 0xD98A0B)
    static let red = Color(hex: 0xFF4D5E)
    static let green = Color(hex: 0x3BE28A)
    static let text2 = Color.white.opacity(0.6)
    static let text3 = Color.white.opacity(0.38)

    static let goldGradient = LinearGradient(colors: [goldLight, gold, goldDeep], startPoint: .top, endPoint: .bottom)
    static let electricGradient = LinearGradient(colors: [cyan, electric], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let strokeGradient = LinearGradient(colors: [.white.opacity(0.18), .white.opacity(0.03)], startPoint: .top, endPoint: .bottom)

    static func result(_ v: Double) -> Color { v > 0 ? green : (v < 0 ? red : text2) }
}

// MARK: - Deterministic random

struct SeededRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    init(string: String) {
        var h: UInt64 = 1469598103934665603
        for b in string.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        self.init(seed: h)
    }
    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double((state >> 33) % 1_000_000) / 1_000_000
    }
    mutating func int(_ upper: Int) -> Int { min(upper - 1, Int(next() * Double(upper))) }
}

// MARK: - Animated background (slow drifting light, no blur cost)

struct VoltBackground: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                ctx.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .linearGradient(Gradient(colors: [Volt.navy, Volt.ink, Volt.ink]),
                                               startPoint: .zero, endPoint: CGPoint(x: size.width * 0.3, y: size.height)))
                func orb(_ c: Color, _ r: CGFloat, _ x: Double, _ y: Double, _ a: Double) {
                    let center = CGPoint(x: size.width * x, y: size.height * y)
                    ctx.fill(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                             with: .radialGradient(Gradient(colors: [c.opacity(a), c.opacity(0)]),
                                                   center: center, startRadius: 0, endRadius: r))
                }
                orb(Volt.electric, 380, 0.15 + 0.12 * sin(t * 0.13), 0.05 + 0.05 * cos(t * 0.11), 0.22)
                orb(Volt.cyan, 260, 0.9 + 0.08 * cos(t * 0.09), 0.42 + 0.1 * sin(t * 0.12), 0.06)
                orb(Volt.gold, 260, 0.35 + 0.15 * sin(t * 0.07), 1.0 + 0.04 * cos(t * 0.1), 0.07)

                // faint tech grid
                var grid = Path()
                let step: CGFloat = 34
                var x: CGFloat = 0
                while x < size.width { grid.move(to: CGPoint(x: x, y: 0)); grid.addLine(to: CGPoint(x: x, y: size.height)); x += step }
                var y: CGFloat = 0
                while y < size.height { grid.move(to: CGPoint(x: 0, y: y)); grid.addLine(to: CGPoint(x: size.width, y: y)); y += step }
                _ = grid
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - Lightning (used sparingly)

struct LightningPath: Shape {
    var seed: UInt64
    var segments = 8

    func path(in rect: CGRect) -> Path {
        var rng = SeededRandom(seed: seed)
        var p = Path()
        var pt = CGPoint(x: rect.midX + (rng.next() - 0.5) * rect.width * 0.3, y: rect.minY)
        p.move(to: pt)
        var branchFrom: CGPoint?
        for i in 1...segments {
            let y = rect.minY + rect.height * CGFloat(i) / CGFloat(segments)
            let x = rect.midX + (rng.next() - 0.5) * rect.width * 0.9
            pt = CGPoint(x: x, y: y)
            p.addLine(to: pt)
            if i == segments / 2 { branchFrom = pt }
        }
        if let b = branchFrom {
            p.move(to: b)
            var bp = b
            for _ in 0..<3 {
                bp = CGPoint(x: bp.x + (rng.next() - 0.2) * rect.width * 0.35, y: bp.y + rect.height * 0.09)
                p.addLine(to: bp)
            }
        }
        return p
    }
}

/// A bolt that flashes briefly every `period` seconds, then disappears.
struct LightningFlash: View {
    var period: Double = 6
    var offset: Double = 0
    var color: Color = Volt.cyan
    var startDate = Date(timeIntervalSinceReferenceDate: 0)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { tl in
            let t = tl.date.timeIntervalSince(startDate) + offset
            let cycle = floor(t / period)
            let phase = t - cycle * period
            let alpha: Double = {
                guard phase < 0.42 else { return 0 }
                let flicker = (phase < 0.07 || (phase > 0.13 && phase < 0.24)) ? 1.0 : 0.3
                return flicker * (1 - phase / 0.42)
            }()
            ZStack {
                LightningPath(seed: UInt64(abs(cycle)))
                    .stroke(color, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                    .blur(radius: 7)
                LightningPath(seed: UInt64(abs(cycle)))
                    .stroke(.white, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
            }
            .opacity(alpha)
        }
        .allowsHitTesting(false)
    }
}

struct VoltAuthBackground: View {
    var lightningStart = Date(timeIntervalSinceReferenceDate: 0)

    var body: some View {
        ZStack {
            VoltBackground()

            HStack {
                LightningFlash(period: 7, startDate: lightningStart)
                    .frame(width: 70, height: 220)
                Spacer()
                LightningFlash(period: 9, offset: 3.5, startDate: lightningStart)
                    .frame(width: 70, height: 260)
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(.top, 30)
            .opacity(0.8)
        }
        .allowsHitTesting(false)
    }
}

struct Rays: View {
    var count = 24
    var color: Color = .white.opacity(0.05)
    var body: some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let r = max(size.width, size.height)
            let step = Double.pi * 2 / Double(count)
            for i in stride(from: 0, to: count, by: 2) {
                let a0 = Double(i) * step, a1 = a0 + step
                var p = Path()
                p.move(to: c)
                p.addLine(to: CGPoint(x: c.x + cos(a0) * r, y: c.y + sin(a0) * r))
                p.addLine(to: CGPoint(x: c.x + cos(a1) * r, y: c.y + sin(a1) * r))
                p.closeSubpath()
                ctx.fill(p, with: .color(color))
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Cards, buttons, effects

extension View {
    func voltCard(padding: CGFloat = 16, radius: CGFloat = 14) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Volt.panel.opacity(0.55))
            )
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75))
    }

    /// Fades and lifts the view in when it first appears.
    func appearIn(_ delay: Double = 0) -> some View { modifier(AppearIn(delay: delay)) }

    func shimmer(active: Bool = true) -> some View { overlay(active ? Sheen().clipShape(Capsule()) : nil) }
}

struct AppearIn: ViewModifier {
    let delay: Double
    @State private var shown = false
    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 22)
            .onAppear {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.85).delay(delay)) { shown = true }
            }
    }
}

/// Glossy light band that sweeps across a surface.
struct Sheen: View {
    @State private var move = false
    var body: some View {
        GeometryReader { g in
            LinearGradient(colors: [.clear, .white.opacity(0.45), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: g.size.width * 0.3)
                .rotationEffect(.degrees(18))
                .offset(x: move ? g.size.width * 1.2 : -g.size.width * 0.5)
                .onAppear {
                    withAnimation(.easeInOut(duration: 2.4).delay(0.8).repeatForever(autoreverses: false)) { move = true }
                }
        }
        .blendMode(.plusLighter)
        .allowsHitTesting(false)
    }
}

struct ShakeEffect: GeometryEffect {
    var travel: CGFloat = 8
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: travel * sin(animatableData * .pi * 4), y: 0))
    }
}

// MARK: - Brand

struct VoltLogo: View {
    let size: CGFloat

    var body: some View {
        Image("logo")
            .renderingMode(.original)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
    }
}

struct VoltMark: View {
    var size: CGFloat = 44
    @State private var glow = false

    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [Volt.electric, Volt.deep, Volt.ink], center: .center, startRadius: 1, endRadius: size * 0.6))
            Circle()
                .stroke(Volt.goldGradient, style: StrokeStyle(lineWidth: size * 0.07, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(size * 0.035)
            Image(systemName: "bolt.fill")
                .font(.system(size: size * 0.48, weight: .black))
                .foregroundStyle(Volt.goldGradient)
                .shadow(color: Volt.cyan.opacity(glow ? 0.95 : 0.25), radius: glow ? size * 0.22 : size * 0.06)
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { glow = true }
        }
    }
}

struct VoltWordmark: View {
    var size: CGFloat = 40
    var body: some View {
        HStack(spacing: size * 0.25) {
            VoltLogo(size: size)
            VStack(alignment: .leading, spacing: -size * 0.06) {
                Text("VOLT")
                    .font(.system(size: size * 0.62, weight: .semibold, design: .serif))
                    .tracking(size * 0.03)
                    .foregroundStyle(.white)
                Text("STRIKE")
                    .font(.system(size: size * 0.26, weight: .heavy))
                    .tracking(size * 0.2)
                    .foregroundStyle(Volt.gold)
            }
        }
    }
}

// MARK: - Small pieces

struct Eyebrow: View {
    let text: String
    var color: Color = Volt.goldLight.opacity(0.75)
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .heavy))
            .tracking(1.8)
            .foregroundStyle(color)
    }
}

struct SectionHeader: View {
    let title: String
    var action: String? = nil
    var onAction: (() -> Void)? = nil
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(.title3, design: .serif).weight(.bold))
                .foregroundStyle(.white)
            Spacer()
            if let action, let onAction {
                Button(action, action: onAction)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Volt.cyan)
            }
        }
    }
}

struct CountingText: View {
    let value: Double
    let format: (Double) -> String
    @State private var shown: Double = 0

    var body: some View {
        Text(format(shown))
            .contentTransition(.numericText(value: shown))
            .onAppear {
                withAnimation(.spring(response: 0.9, dampingFraction: 0.9).delay(0.15)) { shown = value }
            }
            .onChange(of: value) { _, v in
                withAnimation(.snappy) { shown = v }
            }
    }
}

struct Pill: View {
    let text: String
    var icon: String? = nil
    var tint: Color = Volt.cyan
    var body: some View {
        HStack(spacing: 4) {
            if let icon { Image(systemName: icon).font(.system(size: 10, weight: .bold)) }
            Text(text).font(.system(size: 11, weight: .bold))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 5).fill(tint.opacity(0.10)))
        .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(tint.opacity(0.3), lineWidth: 0.5))
    }
}

struct SegmentedTabs: View {
    let items: [String]
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { i, title in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { selection = i }
                } label: {
                    Text(title.uppercased())
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.4)
                        .foregroundStyle(selection == i ? Color.white : Volt.text3)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                        .overlay(alignment: .bottom) {
                            Rectangle().fill(selection == i ? Volt.gold : .clear)
                                .frame(height: 2)
                                .allowsHitTesting(false)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == i ? .isSelected : [])
            }
        }
        .background(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5) }
        .sensoryFeedback(.selection, trigger: selection)
    }
}

struct StarRating: View {
    let rating: Int
    var size: CGFloat = 12
    var onSelect: ((Int) -> Void)? = nil

    var body: some View {
        HStack(spacing: size * 0.3) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= rating ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(i <= rating ? AnyShapeStyle(Volt.goldGradient) : AnyShapeStyle(Color.white.opacity(0.25)))
                    .scaleEffect(i <= rating && onSelect != nil ? 1.08 : 1)
                    .symbolEffect(.bounce, value: i <= rating)
                    .onTapGesture { onSelect?(i == rating ? 0 : i) }
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: rating)
    }
}

struct FootNote: View {
    var body: some View {
        HStack(spacing: 8) {
            Text("18+")
                .font(.system(size: 10, weight: .black))
                .padding(5)
                .overlay(Circle().strokeBorder(Volt.text3, lineWidth: 1))
            Text("Members club of a land-based casino. Play responsibly.")
                .font(.caption2)
        }
        .foregroundStyle(Volt.text3)
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }
}

// MARK: - Formatting

enum Fmt {
    static let locale = Locale(identifier: "en_US")

    static func money(_ v: Double, signed: Bool = false) -> String {
        let s = abs(v).formatted(.currency(code: "USD").precision(.fractionLength(0)).locale(locale))
        if v < 0 { return "−\(s)" }
        if signed && v > 0 { return "+\(s)" }
        return s
    }

    static func duration(_ minutes: Int) -> String {
        let h = minutes / 60, m = minutes % 60
        if h == 0 { return "\(m)m" }
        if m == 0 { return "\(h)h" }
        return "\(h)h \(m)m"
    }

    static func date(_ d: Date) -> String { d.formatted(.dateTime.day().month(.abbreviated).year().locale(locale)) }
    static func dayTime(_ d: Date) -> String { d.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute().locale(locale)) }
    static func month(_ d: Date) -> String { d.formatted(.dateTime.month(.wide).year().locale(locale)) }
    static func grouped(_ n: Int) -> String { n.formatted(.number.grouping(.automatic).locale(locale)) }
}

extension Volt {
    static let ok = Color(hex: 0x3BE28A)      // green – open / success
    static let warn = Color(hex: 0xFFB547)    // amber – waitlist / few left
    static let coral = Color(hex: 0xFF6B6B)   // coral – closed / invite only / error
}

// MARK: - Scans
