import SwiftUI

struct ScannerView: View {
    let isSelected: Bool
    @Environment(AppStore.self) private var store
    @State private var mode: ScanMode = .slots
    @State private var result: ScanRecord?
    @State private var error: String?
    @State private var errorTick = 0
    @State private var manualDining = false
    @Namespace private var ns

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 4) {
                        Eyebrow(text: "Earn on every visit")
                        Text("Scan & Earn")
                            .font(.system(size: 34, weight: .semibold, design: .serif))
                            .foregroundStyle(.white)
                    }
                    .padding(.top, 12)
                    .appearIn(0)

                    CreditsStrip(tier: store.loyalty.tierCredits, reward: store.loyalty.rewardCredits)
                        .appearIn(0.04)

                    modePicker.appearIn(0.08)

                    Group {
                        switch mode {
                        case .slots: cameraBlock
                        case .tables: TablesEntry(onSubmit: submit)
                        case .dining:
                            if manualDining { DiningEntry(onSubmit: submit, onCamera: { withAnimation { manualDining = false } }) }
                            else { cameraBlock }
                        }
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    .id(mode.rawValue + "\(manualDining)")
                    .appearIn(0.12)

                    if let error {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Volt.coral)
                            .modifier(ShakeEffect(animatableData: CGFloat(errorTick)))
                            .transition(.opacity)
                    }

                    history.appearIn(0.18)
                    FootNote()
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 120)
            }
            .voltScreen()
            .toolbar(.hidden, for: .navigationBar)
            .overlay { if let result { ScanResultOverlay(record: result) { withAnimation(.spring) { self.result = nil } } } }
            .sensoryFeedback(.success, trigger: result?.id)
            .sensoryFeedback(.error, trigger: errorTick)
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: mode)
        }
    }

    // MARK: Mode picker

    private var modePicker: some View {
        HStack(spacing: 8) {
            ForEach(ScanMode.allCases) { m in
                let on = m == mode
                Button {
                    error = nil
                    manualDining = false
                    mode = m
                } label: {
                    VStack(spacing: 8) {
                        Image(systemName: m.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .symbolEffect(.bounce, value: on)
                        Text(m.short.uppercased())
                            .font(.system(size: 10, weight: .heavy)).tracking(1.4)
                    }
                    .foregroundStyle(on ? Volt.goldLight : Volt.text3)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background {
                        if on {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Volt.gold.opacity(0.10))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Volt.gold.opacity(0.5), lineWidth: 0.75))
                                .matchedGeometryEffect(id: "mode", in: ns)
                        } else {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .sensoryFeedback(.selection, trigger: mode)
    }

    // MARK: Camera

    private var cameraBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            Viewfinder(active: isSelected && result == nil, onCode: handle)
                .frame(height: 300)
            Text(mode.hint)
                .font(.subheadline)
                .foregroundStyle(Volt.text2)
            Text(mode.earns)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(Volt.goldLight.opacity(0.8))
            if mode == .dining {
                Button { withAnimation { manualDining = true } } label: {
                    Label("Enter total", systemImage: "keyboard")
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
    }

    private func handle(_ payload: String) {
        guard result == nil else { return }
        guard let parsed = AppStore.parseScan(payload, mode: mode) else {
            fail(mode == .slots ? "That's not a Volt Strike machine code." : "That's not a Volt Strike receipt code.")
            return
        }
        submit(parsed.amount, parsed.detail)
    }

    private func submit(_ amount: Double, _ detail: String) {
        do {
            let rec = try store.recordScan(mode: mode, amount: amount, detail: detail)
            error = nil
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { result = rec }
        } catch {
            fail(error.localizedDescription)
        }
    }

    private func fail(_ message: String) {
        withAnimation { error = message }
        withAnimation(.linear(duration: 0.4)) { errorTick += 1 }
    }

    // MARK: History

    private var history: some View {
        let scans = store.loyalty.scans.prefix(8)
        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Recent activity")
            if scans.isEmpty {
                Text("Your scans will show up here.")
                    .font(.subheadline).foregroundStyle(Volt.text3)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(scans.enumerated()), id: \.element.id) { i, s in
                        HStack(spacing: 12) {
                            Image(systemName: s.amount == 0 ? "gift.fill" : s.mode.icon)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Volt.gold)
                                .frame(width: 34, height: 34)
                                .background(Circle().fill(Volt.gold.opacity(0.08)))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.detail).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                                Text(Fmt.dayTime(s.date) + (s.amount > 0 ? " · " + Fmt.money(s.amount) : ""))
                                    .font(.caption.monospacedDigit()).foregroundStyle(Volt.text3)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                if s.tierCredits > 0 {
                                    Text("+\(s.tierCredits) TC").foregroundStyle(Volt.cyan)
                                }
                                Text("+\(s.rewardCredits) RC").foregroundStyle(Volt.ok)
                            }
                            .font(.caption.weight(.bold).monospacedDigit())
                        }
                        .padding(.vertical, 10)
                        if i < scans.count - 1 { Divider().overlay(Color.white.opacity(0.06)) }
                    }
                }
                .voltCard(padding: 14)
            }
        }
    }
}

// MARK: - Credits strip

struct CreditsStrip: View {
    let tier: Int
    let reward: Int

    var body: some View {
        HStack(spacing: 0) {
            cell("Tier Credits", tier, Volt.cyan, "bolt.fill")
            Rectangle().fill(Color.white.opacity(0.08)).frame(width: 0.75, height: 40)
            cell("Reward Credits", reward, Volt.gold, "gift.fill")
        }
        .padding(.vertical, 14)
        .voltCard(padding: 0)
    }

    private func cell(_ title: String, _ value: Int, _ tint: Color, _ icon: String) -> some View {
        VStack(spacing: 4) {
            CountingText(value: Double(value)) { Fmt.grouped(Int($0)) }
                .font(.system(size: 26, weight: .semibold, design: .serif).monospacedDigit())
                .foregroundStyle(.white)
            Label(title.uppercased(), systemImage: icon)
                .font(.system(size: 9, weight: .heavy)).tracking(1.3)
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Manual entry: tables

struct TablesEntry: View {
    let onSubmit: (Double, String) -> Void
    @State private var game = 0
    @State private var table = ""
    @State private var amount = ""
    private let games = ["Blackjack", "Roulette", "Baccarat", "Poker"]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(ScanMode.tables.hint).font(.subheadline).foregroundStyle(Volt.text2)
            SegmentedTabs(items: games, selection: $game)
            VoltField(icon: "number", placeholder: "Table number", text: $table, keyboard: .numberPad)
            AmountField(amount: $amount)
            Text(ScanMode.tables.earns)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(Volt.goldLight.opacity(0.8))
            Button {
                let detail = games[game] + (table.isEmpty ? "" : " · Table \(table)")
                onSubmit(Double(amount) ?? 0, detail)
                amount = ""
                hideKeyboard()
            } label: { Label("Submit buy-in", systemImage: "checkmark.seal.fill") }
            .buttonStyle(PrimaryButtonStyle())
        }
        .voltCard()
    }
}

struct DiningEntry: View {
    let onSubmit: (Double, String) -> Void
    let onCamera: () -> Void
    @State private var outlet = 0
    @State private var amount = ""
    private let outlets = ["Copper Coil", "Static Bar", "Shop"]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Enter the total from your receipt.").font(.subheadline).foregroundStyle(Volt.text2)
            SegmentedTabs(items: outlets, selection: $outlet)
            AmountField(amount: $amount)
            Text(ScanMode.dining.earns)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(Volt.goldLight.opacity(0.8))
            Button {
                onSubmit(Double(amount) ?? 0, outlets[outlet])
                amount = ""
                hideKeyboard()
            } label: { Label("Add receipt", systemImage: "checkmark.seal.fill") }
            .buttonStyle(PrimaryButtonStyle())
            Button(action: onCamera) { Label("Scan receipt QR instead", systemImage: "qrcode.viewfinder") }
                .buttonStyle(SecondaryButtonStyle())
        }
        .voltCard()
    }
}

struct AmountField: View {
    @Binding var amount: String
    var body: some View {
        HStack(spacing: 4) {
            Text("$").font(.system(size: 30, weight: .semibold, design: .serif)).foregroundStyle(Volt.gold)
            VoltTextInput(placeholder: "0", text: $amount, keyboard: .decimalPad,
                          font: .monospacedDigitSystemFont(ofSize: 40, weight: .semibold), inputLabel: "Amount")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.08)))
    }
}

// MARK: - Result overlay

struct ScanResultOverlay: View {
    let record: ScanRecord
    let onClose: () -> Void
    @State private var shown = false
    @State private var ring = false

    var body: some View {
        ZStack {
            Color.black.opacity(shown ? 0.6 : 0).ignoresSafeArea()
                .onTapGesture(perform: onClose)
            VStack(spacing: 18) {
                ZStack {
                    Circle().stroke(Volt.gold.opacity(ring ? 0 : 0.6), lineWidth: 2)
                        .frame(width: ring ? 170 : 90, height: ring ? 170 : 90)
                    Circle().fill(Volt.goldGradient).frame(width: 86, height: 86)
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(Volt.ink)
                        .symbolEffect(.bounce, value: shown)
                }
                .frame(height: 120)
                Text("Credits added")
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .foregroundStyle(.white)
                Text(record.detail + (record.amount > 0 ? " · " + Fmt.money(record.amount) : ""))
                    .font(.subheadline).foregroundStyle(Volt.text2)
                HStack(spacing: 12) {
                    if record.tierCredits > 0 { badge("+\(record.tierCredits)", "Tier Credits", Volt.cyan) }
                    badge("+\(record.rewardCredits)", "Reward Credits", Volt.gold)
                }
                Button("Done", action: onClose).buttonStyle(PrimaryButtonStyle())
            }
            .padding(24)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Volt.navy))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Volt.gold.opacity(0.35), lineWidth: 0.75))
            .padding(.horizontal, 26)
            .scaleEffect(shown ? 1 : 0.85)
            .opacity(shown ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { shown = true }
            withAnimation(.easeOut(duration: 1.2).repeatForever(autoreverses: false)) { ring = true }
        }
    }

    private func badge(_ value: String, _ label: String, _ tint: Color) -> some View {
        VStack(spacing: 3) {
            Text(value).font(.system(size: 26, weight: .semibold, design: .serif).monospacedDigit()).foregroundStyle(tint)
            Text(label.uppercased()).font(.system(size: 9, weight: .heavy)).tracking(1.2).foregroundStyle(Volt.text3)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 12).fill(tint.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(tint.opacity(0.3), lineWidth: 0.75))
    }
}
