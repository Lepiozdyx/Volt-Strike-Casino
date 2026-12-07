import SwiftUI
import CoreImage.CIFilterBuiltins

struct ClubView: View {
    @Environment(AppStore.self) private var store
    @State private var checkIn = false

    var body: some View {
        NavigationStack {
            ScrollView {
                if let user = store.currentUser {
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 4) {
                            Eyebrow(text: "Membership")
                            Text("Club")
                                .font(.system(size: 34, weight: .semibold, design: .serif))
                                .foregroundStyle(.white)
                        }
                        .padding(.top, 12)
                        .appearIn(0)

                        VStack(spacing: 12) {
                            MemberCard(user: user)
                            Label("Tap card to show QR · present it at the desk", systemImage: "hand.tap.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Volt.text3)
                        }
                        .appearIn(0.05)

                        Button { checkIn = true } label: {
                            Label(store.visitConfirmedToday ? "Visit confirmed today" : "Confirm visit",
                                  systemImage: store.visitConfirmedToday ? "checkmark.seal.fill" : "bolt.badge.checkmark.fill")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(store.visitConfirmedToday)
                        .opacity(store.visitConfirmedToday ? 0.6 : 1)
                        .appearIn(0.1)

                        ServicesGrid(items: [.events, .findUs, .journal, .settings])
                            .appearIn(0.12)

                        TierLadder(visits: user.visits.count)
                            .appearIn(0.15)

                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Recent visits")
                            if user.visits.isEmpty {
                                Text("No confirmed visits yet. Ask the host for today's code.")
                                    .font(.subheadline).foregroundStyle(Volt.text3)
                            } else {
                                ForEach(user.visits.sorted { $0.date > $1.date }.prefix(5)) { v in
                                    HStack {
                                        Image(systemName: "bolt.circle.fill").foregroundStyle(Volt.gold)
                                        Text(Fmt.dayTime(v.date)).foregroundStyle(.white)
                                        Spacer()
                                        Text("+1").font(.subheadline.weight(.black)).foregroundStyle(Volt.green)
                                    }
                                    .font(.subheadline)
                                }
                            }
                        }
                        .voltCard()
                        .appearIn(0.2)

                        FootNote()
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 110)
                }
            }
            .voltScreen()
            .toolbar(.hidden, for: .navigationBar)
            .voltRoutes()
            .sheet(isPresented: $checkIn) {
                CheckInView()
                    .presentationDetents([.medium, .large])
                    .presentationBackground(Volt.navy)
            }
        }
    }
}

// MARK: - Member card

struct MemberCard: View {
    let user: UserAccount
    @State private var flipped = false
    @State private var tilt: CGSize = .zero
    @State private var didRevealPass = false
    @State private var passCode: (payload: String, image: UIImage)?

    var body: some View {
        ZStack {
            front
                .opacity(flipped ? 0 : 1)
            back
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .opacity(flipped ? 1 : 0)
        }
        .aspectRatio(1.586, contentMode: .fit)
        .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
        .rotation3DEffect(.degrees(Double(tilt.width) / 14), axis: (x: 0, y: 1, z: 0))
        .rotation3DEffect(.degrees(Double(-tilt.height) / 14), axis: (x: 1, y: 0, z: 0))
        .shadow(color: .black.opacity(0.5), radius: 20, y: 12)
        .onTapGesture {
            didRevealPass = true
            withAnimation(.spring(response: 0.7, dampingFraction: 0.78)) { flipped.toggle() }
        }
        .task(id: didRevealPass ? user.qrPayload : nil) {
            guard didRevealPass else { return }
            let payload = user.qrPayload
            guard passCode?.payload != payload else { return }

            let render = Task.detached(priority: .userInitiated) { QRCode.image(payload) }
            guard let image = await render.value, !Task.isCancelled else { return }
            passCode = (payload, image)
        }
        .gesture(
            DragGesture(minimumDistance: 4)
                .onChanged { v in tilt = v.translation }
                .onEnded { _ in withAnimation(.spring(response: 0.5, dampingFraction: 0.5)) { tilt = .zero } }
        )
        .sensoryFeedback(.impact(weight: .medium), trigger: flipped)
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 24, style: .continuous) }

    private var front: some View {
        let tier = user.tier
        return ZStack {
            shape.fill(LinearGradient(colors: [Volt.deep, Volt.navy, Volt.ink], startPoint: .topLeading, endPoint: .bottomTrailing))
            Image(systemName: "bolt.fill")
                .font(.system(size: 210, weight: .black))
                .foregroundStyle(LinearGradient(colors: [Volt.gold.opacity(0.09), Volt.gold.opacity(0.02)], startPoint: .top, endPoint: .bottom))
                .rotationEffect(.degrees(12))
                .offset(x: 90, y: 10)
            VStack(alignment: .leading) {
                HStack {
                    VoltWordmark(size: 28)
                    Spacer()
                    Pill(text: tier.title.uppercased(), icon: tier.symbol, tint: Volt.gold)
                }
                Spacer()
                Text(user.memberNumber)
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MEMBER").font(.system(size: 8, weight: .heavy)).tracking(1.5).foregroundStyle(Volt.text3)
                        Text(user.name.uppercased()).font(.system(size: 13, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("VISITS").font(.system(size: 8, weight: .heavy)).tracking(1.5).foregroundStyle(Volt.text3)
                        Text("\(user.visits.count)").font(.system(size: 13, weight: .bold)).foregroundStyle(Volt.gold)
                    }
                }
            }
            .padding(20)
        }
        .clipShape(shape)
        .overlay(Sheen().clipShape(shape).opacity(0.18))
        .overlay(shape.strokeBorder(Volt.goldGradient.opacity(0.6), lineWidth: 0.75))
    }

    private var back: some View {
        ZStack {
            shape.fill(LinearGradient(colors: [Volt.navy, Volt.ink], startPoint: .top, endPoint: .bottom))
            HStack(spacing: 18) {
                Group {
                    if let passCode, passCode.payload == user.qrPayload {
                        Image(uiImage: passCode.image)
                            .interpolation(.none)
                            .resizable()
                    } else {
                        Color.clear
                    }
                }
                .aspectRatio(1, contentMode: .fit)
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 14).fill(.white))
                VStack(alignment: .leading, spacing: 8) {
                    Eyebrow(text: "Entry pass")
                    Text(user.firstName)
                        .font(.system(.title2, design: .serif).weight(.semibold))
                        .foregroundStyle(.white)
                    Text(user.memberNumber)
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Volt.text2)
                    Text("Show at the entrance or at the host desk.")
                        .font(.caption)
                        .foregroundStyle(Volt.text3)
                }
                Spacer(minLength: 0)
            }
            .padding(20)
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Volt.strokeGradient, lineWidth: 1.5))
    }
}

enum QRCode {
    private static let context = CIContext()

    static func image(_ string: String) -> UIImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(string.utf8)
        f.correctionLevel = "M"
        guard let out = f.outputImage?.transformed(by: CGAffineTransform(scaleX: 10, y: 10)),
              let cg = context.createCGImage(out, from: out.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

// MARK: - Tier ladder

struct TierLadder: View {
    let visits: Int

    var body: some View {
        let current = Tier.forVisits(visits)
        VStack(alignment: .leading, spacing: 0) {
            SectionHeader(title: "Tier ladder").padding(.bottom, 14)
            ForEach(Tier.allCases.reversed()) { t in
                let reached = visits >= t.threshold
                let isCurrent = t == current
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 0) {
                        ZStack {
                            Circle()
                                .fill(reached ? AnyShapeStyle(LinearGradient(colors: t.colors, startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Color.white.opacity(0.06)))
                                .frame(width: 38, height: 38)
                            Image(systemName: t.symbol)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(reached ? Volt.ink : Volt.text3)
                                .symbolEffect(.pulse, isActive: isCurrent)
                        }
                        .overlay(Circle().strokeBorder(isCurrent ? Volt.gold : .clear, lineWidth: 2).padding(-4))
                        if t != .spark {
                            Rectangle()
                                .fill(visits >= t.threshold ? Volt.gold.opacity(0.6) : Color.white.opacity(0.1))
                                .frame(width: 2, height: 26)
                        }
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(t.title)
                                .font(.system(.headline, design: .serif).weight(.semibold))
                                .foregroundStyle(reached ? .white : Volt.text3)
                            if isCurrent { Pill(text: "YOU", tint: Volt.gold) }
                            Spacer()
                            Text(t.threshold == 0 ? "Start" : "\(t.threshold) visits")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(reached ? Volt.gold : Volt.text3)
                        }
                        Text(t.subtitle).font(.caption).foregroundStyle(Volt.text3).lineLimit(2)
                    }
                    .padding(.top, 8)
                }
            }
        }
        .voltCard()
    }
}

// MARK: - Check-in

struct CheckInView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var error: String?
    @State private var shake: CGFloat = 0
    @State private var success = false
    @State private var burst = false
    @State private var focused = false

    var body: some View {
        ZStack {
            VoltBackground().ignoresSafeArea()
            if success { successView.transition(.scale(scale: 0.8).combined(with: .opacity)) }
            else { entry.transition(.opacity) }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.75), value: success)
    }

    private var entry: some View {
        VStack(spacing: 22) {
            VStack(spacing: 6) {
                Image(systemName: "bolt.badge.checkmark.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(Volt.goldGradient)
                    .symbolEffect(.bounce, value: shake)
                Text("Confirm your visit")
                    .font(.system(.title2, design: .serif).weight(.semibold))
                    .foregroundStyle(.white)
                Text("Enter the 4-digit code from the host desk.")
                    .font(.subheadline).foregroundStyle(Volt.text2)
            }
            .padding(.top, 30)

            ZStack {
                VoltTextInput(placeholder: "", text: $code, keyboard: .numberPad, focused: $focused, contentType: .oneTimeCode)
                    .opacity(0.01)
                    .onChange(of: code) { _, v in
                        let digits = String(v.filter(\.isNumber).prefix(4))
                        if digits != v { code = digits }
                        if digits.count == 4 { submit() }
                    }
                HStack(spacing: 12) {
                    ForEach(0..<4, id: \.self) { i in
                        let ch = i < code.count ? String(Array(code)[i]) : ""
                        let active = i == code.count && focused
                        Text(ch)
                            .font(.system(size: 30, weight: .semibold, design: .serif))
                            .foregroundStyle(.white)
                            .frame(width: 60, height: 70)
                            .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06)))
                            .overlay(RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(error != nil ? Volt.red : (active ? Volt.gold : Color.white.opacity(0.12)), lineWidth: active ? 2 : 1))
                            .scaleEffect(ch.isEmpty ? 1 : 1.04)
                            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: ch)
                    }
                }
                .modifier(ShakeEffect(animatableData: shake))
                .contentShape(Rectangle())
                .onTapGesture { focused = true }
            }

            if let error {
                Text(error).font(.footnote.weight(.semibold)).foregroundStyle(Volt.red)
            }

            #if DEBUG
            Text("Demo: today's code is \(AppStore.visitCode())")
                .font(.caption.monospaced())
                .foregroundStyle(Volt.text3)
            #endif
            Spacer()
        }
        .padding(.horizontal, 24)
        .onAppear { focused = true }
    }

    private var successView: some View {
        VStack(spacing: 18) {
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .stroke(Volt.gold.opacity(0.5), lineWidth: 2)
                        .frame(width: 110, height: 110)
                        .scaleEffect(burst ? 2.2 : 0.8)
                        .opacity(burst ? 0 : 0.9)
                        .animation(.easeOut(duration: 1.4).repeatForever(autoreverses: false).delay(Double(i) * 0.4), value: burst)
                }
                VoltMark(size: 100)
            }
            .frame(height: 220)
            Text("Visit confirmed")
                .font(.system(.title, design: .serif).weight(.semibold))
                .foregroundStyle(.white)
            if let user = store.currentUser {
                Text("\(user.visits.count) visits · \(user.tier.title) tier")
                    .font(.headline).foregroundStyle(Volt.gold)
            }
            Button("Done") { dismiss() }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 40)
                .padding(.top, 10)
        }
        .sensoryFeedback(.success, trigger: success)
        .onAppear { burst = true }
    }

    private func submit() {
        do {
            try store.confirmVisit(code: code)
            focused = false
            error = nil
            success = true
        } catch {
            self.error = error.localizedDescription
            code = ""
            withAnimation(.linear(duration: 0.4)) { shake += 1 }
        }
    }
}
