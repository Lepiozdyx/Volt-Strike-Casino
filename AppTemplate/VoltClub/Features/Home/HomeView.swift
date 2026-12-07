import SwiftUI

struct HomeView: View {
    @Environment(AppStore.self) private var store
    @Binding var tab: AppTab
    @State private var newSession = false

    var body: some View {
        let sessions = store.mySessions
        let stats = Stats(sessions)
        NavigationStack {
            ScrollView {
                if let user = store.currentUser {
                    VStack(alignment: .leading, spacing: 26) {
                        header(user).appearIn(0)

                        Button { tab = .rewards } label: {
                            CreditsStrip(tier: store.loyalty.tierCredits, reward: store.loyalty.rewardCredits)
                        }
                        .buttonStyle(.plain)
                        .appearIn(0.03)

                        HStack(spacing: 8) {
                            ForEach([Route.events, .journal, .findUs], id: \.self) { r in
                                NavigationLink(value: r) {
                                    VStack(spacing: 7) {
                                        Image(systemName: r.icon).font(.system(size: 17, weight: .semibold)).foregroundStyle(Volt.gold).frame(height: 22)
                                        Text(r.title.uppercased()).font(.system(size: 10, weight: .heavy)).tracking(1.2).foregroundStyle(.white)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Volt.panel.opacity(0.55)))
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .appearIn(0.05)

                        UpcomingEvents().appearIn(0.07)

                        // Result headline
                        VStack(alignment: .leading, spacing: 4) {
                            Eyebrow(text: "Overall result")
                            CountingText(value: stats.net) { Fmt.money($0, signed: true) }
                                .font(.system(size: 54, weight: .semibold, design: .serif))
                                .foregroundStyle(Volt.result(stats.net))
                            Text("\(stats.count) sessions · \(Fmt.duration(stats.minutes)) on the floor")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Volt.text2)
                        }
                        .appearIn(0.05)

                        // Three ring gauges
                        HStack(spacing: 0) {
                            StatRing(value: stats.winRate, label: "Win rate",
                                     text: "\(Int((stats.winRate * 100).rounded()))%", colors: [Volt.goldLight, Volt.gold], delay: 0.2)
                            StatRing(value: stats.spent == 0 ? 0 : min(stats.returned / stats.spent, 1), label: "Payback",
                                     text: stats.spent == 0 ? "–" : "\(Int((stats.returned / stats.spent * 100).rounded()))%",
                                     colors: [Volt.goldLight, Volt.gold], delay: 0.32)
                            StatRing(value: min(Double(stats.avgMinutes) / 180, 1), label: "Avg session",
                                     text: Fmt.duration(stats.avgMinutes), colors: [Volt.goldLight, Volt.gold], delay: 0.44)
                        }
                        .padding(.vertical, 18)
                        .voltCard(padding: 6, radius: 26)
                        .appearIn(0.1)

                        TopMachines(sessions: sessions, onLog: { newSession = true })
                            .appearIn(0.18)

                        FootNote()
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 120)
                }
            }
            .voltScreen()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { MachineDetailView(slotID: $0) }
            .voltRoutes()
            .sheet(isPresented: $newSession) { SessionFormView() }
        }
    }

    private func header(_ user: UserAccount) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Eyebrow(text: greeting)
                Text(user.firstName)
                    .font(.system(size: 34, weight: .semibold, design: .serif))
                    .foregroundStyle(.white)
                Button { tab = .club } label: {
                    Pill(text: "\(user.tier.title) · \(user.visits.count) visits", icon: user.tier.symbol, tint: Volt.gold)
                }
                .buttonStyle(.plain)
            }
            Spacer()
            Button { newSession = true } label: {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(Volt.ink)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(Volt.goldGradient))
            }
        }
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: .now)
        return h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"
    }
}

// MARK: - Ring gauge

struct StatRing: View {
    let value: Double
    let label: String
    let text: String
    let colors: [Color]
    var delay: Double = 0
    @State private var fill: Double = 0

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.08), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: fill)
                    .stroke(AngularGradient(colors: colors + [colors[0]], center: .center),
                            style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(text)
                    .font(.system(size: 17, weight: .semibold, design: .serif))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .padding(.horizontal, 10)
            }
            .frame(width: 90, height: 90)
            Text(label.uppercased())
                .font(.system(size: 10, weight: .heavy))
                .tracking(1.3)
                .foregroundStyle(Volt.text3)
        }
        .frame(maxWidth: .infinity)
        .onAppear { withAnimation(.spring(response: 1.2, dampingFraction: 0.8).delay(delay)) { fill = value } }
        .onChange(of: value) { _, v in withAnimation(.spring) { fill = v } }
    }
}

// MARK: - Personal ranking of machines

struct TopMachines: View {
    let sessions: [GameSession]
    let onLog: () -> Void
    @State private var grow = false

    private struct Row: Identifiable {
        let slot: Slot
        let net: Double
        let count: Int
        let minutes: Int
        var id: String { slot.id }
    }

    private var rows: [Row] {
        Dictionary(grouping: sessions, by: \.slotID)
            .map { id, list in
                Row(slot: SlotCatalog.slot(id), net: list.reduce(0) { $0 + $1.net },
                    count: list.count, minutes: list.reduce(0) { $0 + $1.durationMinutes })
            }
            .sorted { $0.net > $1.net }
    }

    var body: some View {
        let rows = rows
        let maxAbs = max(rows.map { abs($0.net) }.max() ?? 1, 1)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("Your top machines")
                    .font(.system(.title2, design: .serif).weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text("by result").font(.caption.weight(.semibold)).foregroundStyle(Volt.text3)
            }

            if rows.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "trophy").font(.system(size: 40)).foregroundStyle(Volt.goldGradient)
                    Text("Your ranking appears after the first session.")
                        .font(.subheadline).foregroundStyle(Volt.text2)
                        .multilineTextAlignment(.center)
                    Button("Log a session", action: onLog).buttonStyle(PrimaryButtonStyle(compact: true))
                        .frame(width: 200)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { i, r in
                        NavigationLink(value: r.slot.id) {
                            row(r, rank: i + 1, share: abs(r.net) / maxAbs, delay: Double(i) * 0.08)
                        }
                        .buttonStyle(.plain)
                        if i < rows.count - 1 {
                            Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 104)
                        }
                    }
                }
                .voltCard(padding: 6, radius: 24)
            }
        }
        .onAppear { grow = true }
    }

    private func row(_ r: Row, rank: Int, share: Double, delay: Double) -> some View {
        let tint = Volt.result(r.net)
        return HStack(spacing: 12) {
            Text("\(rank)")
                .font(.system(size: rank <= 3 ? 26 : 18, weight: .semibold, design: .serif))
                .foregroundStyle(rank <= 3 ? AnyShapeStyle(Volt.goldGradient) : AnyShapeStyle(Volt.text3))
                .frame(width: 28)
            SlotThumb(slot: r.slot, size: 52)
                .overlay(alignment: .topTrailing) {
                    if rank == 1 {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Volt.gold)
                            .padding(4)
                            .background(Circle().fill(Volt.ink))
                            .offset(x: 8, y: -8)
                    }
                }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(r.slot.name)
                        .font(.system(.subheadline, design: .serif).weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer()
                    Text(Fmt.money(r.net, signed: true))
                        .font(.system(.subheadline, design: .serif).weight(.semibold))
                        .foregroundStyle(tint)
                }
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.07))
                        Capsule()
                            .fill(LinearGradient(colors: [tint.opacity(0.6), tint], startPoint: .leading, endPoint: .trailing))
                            .frame(width: grow ? max(6, g.size.width * share) : 0)
                                                        .animation(.spring(response: 0.9, dampingFraction: 0.8).delay(0.3 + delay), value: grow)
                    }
                }
                .frame(height: 3)
                Text("\(r.count) \(r.count == 1 ? "session" : "sessions") · \(Fmt.duration(r.minutes))")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Volt.text3)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

// MARK: - Upcoming events carousel

struct UpcomingEvents: View {
    @Environment(AppStore.self) private var store
    @State private var open: ClubEvent?

    var body: some View {
        let upcoming = EventCatalog.all.filter { $0.date > .now }.sorted { $0.date < $1.date }.prefix(5)
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Coming up")
                    .font(.system(.title2, design: .serif).weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                NavigationLink(value: Route.events) {
                    Text("Calendar").font(.subheadline.weight(.semibold)).foregroundStyle(Volt.cyan)
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(upcoming) { e in
                        Button { open = e } label: {
                            VStack(alignment: .leading, spacing: 0) {
                                EventBanner(event: e, height: 92)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(e.title).font(.system(.subheadline, design: .serif).weight(.bold))
                                        .foregroundStyle(.white).lineLimit(1)
                                    HStack(spacing: 5) {
                                        Circle().fill(store.registration(for: e) != nil ? Volt.cyan : e.status.color).frame(width: 6, height: 6)
                                        Text(store.registration(for: e) != nil ? "Registered" : e.status.title)
                                            .font(.caption2.weight(.semibold)).foregroundStyle(Volt.text2)
                                        Spacer()
                                        Text(e.costText).font(.caption2.weight(.bold).monospacedDigit()).foregroundStyle(Volt.goldLight)
                                    }
                                }
                                .padding(12)
                            }
                            .frame(width: 230)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Volt.panel.opacity(0.55)))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75))
                        }
                        .buttonStyle(.plain)
                        .scrollTransition(.interactive) { c, phase in
                            c.scaleEffect(phase.isIdentity ? 1 : 0.94).opacity(phase.isIdentity ? 1 : 0.7)
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollClipDisabled()
        }
        .sheet(item: $open) { EventDetailView(event: $0) }
    }
}
