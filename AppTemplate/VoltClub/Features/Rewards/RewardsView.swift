import SwiftUI

struct RewardsView: View {
    @Environment(AppStore.self) private var store
    @State private var section = 0
    @State private var selected: Reward?
    @State private var showing: Redemption?

    var body: some View {
        let l = store.loyalty
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 4) {
                            Eyebrow(text: "Spend your credits")
                            Text("Rewards")
                                .font(.system(size: 34, weight: .semibold, design: .serif))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            CountingText(value: Double(l.rewardCredits)) { Fmt.grouped(Int($0)) }
                                .font(.system(size: 28, weight: .semibold, design: .serif).monospacedDigit())
                                .foregroundStyle(Volt.goldGradient)
                            Text("REWARD CREDITS").font(.system(size: 9, weight: .heavy)).tracking(1.3).foregroundStyle(Volt.text3)
                        }
                    }
                    .padding(.top, 12)
                    .appearIn(0)

                    WeeklyBonus().appearIn(0.05)

                    SegmentedTabs(items: ["Catalog", "My rewards (\(l.redemptions.filter(\.isActive).count))"], selection: $section)
                        .appearIn(0.1)

                    if section == 0 {
                        LazyVStack(spacing: 12) {
                            ForEach(Array(RewardCatalog.all.enumerated()), id: \.element.id) { i, r in
                                Button { selected = r } label: { RewardRow(reward: r, balance: l.rewardCredits) }
                                    .buttonStyle(.plain)
                                    .appearIn(0.12 + Double(i) * 0.03)
                            }
                        }
                    } else {
                        myRewards(l)
                    }
                    FootNote()
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 120)
                .animation(.spring(response: 0.4, dampingFraction: 0.85), value: section)
            }
            .voltScreen()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $selected) { r in
                RewardDetailView(reward: r) { redemption in
                    selected = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { showing = redemption }
                }
            }
            .sheet(item: $showing) { RedemptionView(redemption: $0) }
        }
    }

    @ViewBuilder
    private func myRewards(_ l: Loyalty) -> some View {
        if l.redemptions.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "gift").font(.system(size: 36)).foregroundStyle(Volt.goldGradient)
                Text("Redeemed rewards appear here with their QR code.")
                    .font(.subheadline).foregroundStyle(Volt.text2).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 30)
        } else {
            VStack(spacing: 10) {
                ForEach(l.redemptions) { r in
                    Button { showing = r } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "qrcode")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(r.isActive ? Volt.gold : Volt.text3)
                                .frame(width: 44, height: 44)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.05)))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(r.reward.title).font(.system(.subheadline, design: .serif).weight(.bold)).foregroundStyle(.white)
                                Text(r.code).font(.caption.monospaced()).foregroundStyle(Volt.text3)
                            }
                            Spacer()
                            Pill(text: r.isActive ? "Until \(Fmt.date(r.expires))" : "Expired",
                                 tint: r.isActive ? Volt.ok : Volt.coral)
                        }
                        .voltCard(padding: 12)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - Catalog row

struct RewardRow: View {
    let reward: Reward
    let balance: Int

    var body: some View {
        let progress = min(Double(balance) / Double(reward.cost), 1)
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(LinearGradient(colors: [reward.tint.opacity(0.22), reward.tint.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: reward.icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(reward.tint)
            }
            .frame(width: 56, height: 56)
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(reward.tint.opacity(0.3), lineWidth: 0.75))

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(reward.title).font(.system(.headline, design: .serif)).foregroundStyle(.white)
                    Spacer()
                    Text("\(Fmt.grouped(reward.cost)) RC")
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(progress >= 1 ? Volt.gold : Volt.text2)
                }
                Text(reward.subtitle).font(.caption).foregroundStyle(Volt.text2).lineLimit(1)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.07))
                        Capsule().fill(progress >= 1 ? Volt.ok : Volt.gold.opacity(0.7))
                            .frame(width: max(4, g.size.width * progress))
                    }
                }
                .frame(height: 3)
                Text(progress >= 1 ? "Ready to redeem" : "\(Fmt.grouped(reward.cost - balance)) RC to go")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(progress >= 1 ? Volt.ok : Volt.text3)
            }
        }
        .voltCard(padding: 12)
    }
}

// MARK: - Reward detail & redeem

struct RewardDetailView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let reward: Reward
    let onRedeemed: (Redemption) -> Void
    @State private var confirm = false
    @State private var error: String?

    var body: some View {
        let balance = store.loyalty.rewardCredits
        let enough = balance >= reward.cost
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: 190)
                    .overlay {
                        ZStack {
                            LinearGradient(colors: [reward.tint.opacity(0.35), Volt.navy], startPoint: .top, endPoint: .bottom)
                            Rays(count: 28, color: reward.tint.opacity(0.08)).frame(width: 600, height: 600)
                            Image(systemName: reward.icon)
                                .font(.system(size: 64, weight: .semibold))
                                .foregroundStyle(reward.tint)
                                .shadow(color: reward.tint.opacity(0.5), radius: 20)
                        }
                    }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow(text: reward.category)
                    Text(reward.title).font(.system(size: 30, weight: .semibold, design: .serif)).foregroundStyle(.white)
                    Text(reward.subtitle).font(.subheadline).foregroundStyle(Volt.text2)
                }

                HStack(spacing: 0) {
                    fact("\(Fmt.grouped(reward.cost))", "Cost, RC")
                    fact("\(Fmt.grouped(balance))", "Your balance")
                    fact("\(reward.validDays) days", "Valid for")
                }
                .padding(.vertical, 14)
                .voltCard(padding: 0)

                InstructionList(title: "How to redeem", steps: reward.howTo)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Terms").font(.system(.headline, design: .serif)).foregroundStyle(.white)
                    Text(reward.terms).font(.footnote).foregroundStyle(Volt.text2)
                }

                if let error { Text(error).font(.footnote.weight(.semibold)).foregroundStyle(Volt.coral) }

                Button { confirm = true } label: {
                    Text(enough ? "Redeem for \(Fmt.grouped(reward.cost)) RC" : "\(Fmt.grouped(reward.cost - balance)) RC to go")
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!enough)
                .opacity(enough ? 1 : 0.5)
            }
            .padding(20)
        }
        .background(Volt.navy.ignoresSafeArea())
        .presentationDragIndicator(.visible)
        .alert("Redeem \(reward.title)?", isPresented: $confirm) {
            Button("Cancel", role: .cancel) {}
            Button("Redeem") {
                do { onRedeemed(try store.redeem(reward)) } catch { self.error = error.localizedDescription }
            }
        } message: {
            Text("\(Fmt.grouped(reward.cost)) Reward Credits will be deducted. You'll get a QR code valid for \(reward.validDays) days.")
        }
    }

    private func fact(_ v: String, _ l: String) -> some View {
        VStack(spacing: 3) {
            Text(v).font(.system(.title3, design: .serif).weight(.semibold).monospacedDigit()).foregroundStyle(.white)
            Text(l.uppercased()).font(.system(size: 9, weight: .heavy)).tracking(1.2).foregroundStyle(Volt.text3)
        }
        .frame(maxWidth: .infinity)
    }
}

struct InstructionList: View {
    let title: String
    let steps: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.system(.headline, design: .serif)).foregroundStyle(.white)
            ForEach(Array(steps.enumerated()), id: \.offset) { i, s in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(i + 1)")
                        .font(.system(size: 13, weight: .bold, design: .serif))
                        .foregroundStyle(Volt.ink)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Volt.goldGradient))
                    Text(s).font(.subheadline).foregroundStyle(Volt.text2).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .voltCard()
    }
}

// MARK: - QR pass (rewards & events)

struct QRPassView: View {
    let eyebrow: String
    let title: String
    let code: String
    let payload: String
    let validity: String
    let validityColor: Color
    let stepsTitle: String
    let steps: [String]
    let terms: String?
    var extra: AnyView? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var fullscreen = false
    @State private var copied = false
    @State private var appear = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 6) {
                    Eyebrow(text: eyebrow)
                    Text(title).font(.system(size: 28, weight: .semibold, design: .serif)).foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    Pill(text: validity, tint: validityColor)
                }
                .padding(.top, 10)

                qr
                    .frame(width: 230, height: 230)
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 20).fill(.white))
                    .rotation3DEffect(.degrees(appear ? 0 : 80), axis: (x: 1, y: 0, z: 0))
                    .opacity(appear ? 1 : 0)
                    .onTapGesture { fullscreen = true }

                Text(code)
                    .font(.system(.title3, design: .monospaced).weight(.semibold))
                    .foregroundStyle(Volt.goldLight)
                    .tracking(2)

                ActionButtonRow {
                    Button { fullscreen = true } label: { Label("Show QR", systemImage: "qrcode") }
                        .buttonStyle(PrimaryButtonStyle())
                    Button {
                        UIPasteboard.general.string = instructionsText
                        withAnimation { copied = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { withAnimation { copied = false } }
                    } label: {
                        Label(copied ? "Copied" : "Copy instructions", systemImage: copied ? "checkmark" : "doc.on.doc")
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                .sensoryFeedback(.success, trigger: copied) { _, new in new }

                if let extra { extra }

                InstructionList(title: stepsTitle, steps: steps)
                if let terms {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Terms").font(.system(.headline, design: .serif)).foregroundStyle(.white)
                        Text(terms).font(.footnote).foregroundStyle(Volt.text2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(20)
        }
        .background(Volt.navy.ignoresSafeArea())
        .presentationDragIndicator(.visible)
        .onAppear { withAnimation(.spring(response: 0.7, dampingFraction: 0.75).delay(0.1)) { appear = true } }
        .fullScreenCover(isPresented: $fullscreen) {
            ZStack {
                Color.white.ignoresSafeArea()
                VStack(spacing: 24) {
                    Text(title).font(.system(.title2, design: .serif).weight(.semibold)).foregroundStyle(.black)
                    qr.frame(width: 300, height: 300)
                    Text(code).font(.system(.title3, design: .monospaced).weight(.bold)).foregroundStyle(.black)
                    Text("Tap anywhere to close").font(.footnote).foregroundStyle(.gray)
                }
            }
            .onTapGesture { fullscreen = false }
            .onAppear { UIScreen.main.brightness = 1 }
        }
    }

    private var qr: some View {
        Group {
            if let img = QRCode.image(payload) {
                Image(uiImage: img).interpolation(.none).resizable().scaledToFit()
            }
        }
    }

    private var instructionsText: String {
        var s = "\(title)\nCode: \(code)\n\(validity)\n\n\(stepsTitle):\n"
        s += steps.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
        if let terms { s += "\n\nTerms: \(terms)" }
        return s
    }
}

struct RedemptionView: View {
    let redemption: Redemption
    var body: some View {
        let r = redemption.reward
        QRPassView(eyebrow: "Reward voucher", title: r.title, code: redemption.code,
                   payload: "VOLTCLUB|REWARD|\(r.id)|\(redemption.code)",
                   validity: redemption.isActive ? "Valid until \(Fmt.date(redemption.expires))" : "Expired \(Fmt.date(redemption.expires))",
                   validityColor: redemption.isActive ? Volt.ok : Volt.coral,
                   stepsTitle: "How to redeem", steps: r.howTo, terms: r.terms)
    }
}
