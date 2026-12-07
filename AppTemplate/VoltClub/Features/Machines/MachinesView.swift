import SwiftUI

// MARK: - Artwork

struct SlotCover: View {
    let slot: Slot
    var showTitle = true

    var body: some View {
        if let art = slot.artwork {
            Color.clear
                .overlay(alignment: .bottom) { Image(uiImage: art).resizable().scaledToFill() }
                .clipped()
        } else {
            drawn
        }
    }

    private var drawn: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                RadialGradient(colors: [slot.colors[0], slot.colors.count > 1 ? slot.colors[1] : Volt.navy, Volt.ink],
                               center: .center, startRadius: 4, endRadius: s * 0.85)
                Rays(count: 28, color: .white.opacity(0.06))
                Circle()
                    .strokeBorder(Volt.goldGradient, lineWidth: s * 0.035)
                    .background(Circle().fill(RadialGradient(colors: [Volt.electric.opacity(0.5), Volt.ink.opacity(0.6)], center: .center, startRadius: 1, endRadius: s * 0.3)))
                    .frame(width: s * 0.52, height: s * 0.52)
                    .shadow(color: Volt.cyan.opacity(0.6), radius: s * 0.05)
                    .offset(y: showTitle ? -s * 0.08 : 0)
                SymbolGlyph(symbol: slot.hero, size: s * 0.52)
                    .shadow(color: .black.opacity(0.4), radius: 6, y: 4)
                    .offset(y: showTitle ? -s * 0.08 : 0)
                if showTitle {
                    VStack {
                        Spacer()
                        Text(slot.name.uppercased())
                            .font(.system(size: max(12, s * 0.1), weight: .black, design: .rounded))
                            .foregroundStyle(Volt.goldGradient)
                            .shadow(color: Volt.electric, radius: 0, x: 0, y: 2)
                            .shadow(color: .black.opacity(0.7), radius: 4)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.6)
                            .padding(.horizontal, 8)
                            .padding(.bottom, s * 0.07)
                    }
                }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
    }
}

struct SlotThumb: View {
    let slot: Slot
    var size: CGFloat = 52
    var body: some View {
        SlotCover(slot: slot, showTitle: false)
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous).strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
    }
}

/// Renders a reel symbol. Draws the coin and BAR so they look consistent on every device.
struct SymbolGlyph: View {
    let symbol: String
    let size: CGFloat
    /// Custom artwork for reel symbols; falls back to the drawn glyph when missing.
    static let art: [String: String] = [
        "🪙": "sym-coin", "💰": "sym-moneycoin", "🔔": "sym-bell",
        "7️⃣": "sym-seven", "🍇": "sym-plum",
    ]

    var body: some View {
        if let name = Self.art[symbol], let img = UIImage(named: name) {
            Image(uiImage: img)
                .resizable()
                .scaledToFit()
                .frame(width: size * 0.78, height: size * 0.78)
        } else {
            glyph
        }
    }

    @ViewBuilder
    private var glyph: some View {
        switch symbol {
        case "🪙":
            ZStack {
                Circle().fill(Volt.goldGradient)
                Circle().strokeBorder(Volt.goldDeep, lineWidth: size * 0.05).padding(size * 0.09)
                Image(systemName: "bolt.fill")
                    .font(.system(size: size * 0.24, weight: .black))
                    .foregroundStyle(Volt.goldDeep)
            }
            .frame(width: size * 0.52, height: size * 0.52)
            .shadow(color: Volt.gold.opacity(0.5), radius: size * 0.06)
        case "BAR":
            Text("BAR")
                .font(.system(size: size * 0.3, weight: .semibold, design: .serif))
                .foregroundStyle(Volt.goldGradient)
        default:
            Text(symbol).font(.system(size: size * 0.5))
        }
    }
}

// MARK: - Machines deck

struct MachinesView: View {
    @Environment(AppStore.self) private var store
    @State private var filter = 0
    @State private var selectedID: String?
    @State private var drag: CGFloat = 0
    @State private var previewSlot: Slot?
    @State private var path = NavigationPath()

    private var list: [Slot] {
        SlotCatalog.all.filter { slot in
            let p = store.prefs(for: slot.id)
            switch filter {
            case 1: return p.favorite
            case 2: return p.played
            case 3: return slot.isNew
            default: return true
            }
        }
    }

    var body: some View {
        let slots = list
        let index = currentIndex(slots)
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 2) {
                            Eyebrow(text: "Floor guide")
                            Text("Machines")
                                .font(.system(size: 34, weight: .semibold, design: .serif))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        if !slots.isEmpty {
                            Text("\(index + 1) / \(slots.count)")
                                .font(.system(.title3, design: .serif).weight(.semibold))
                                .foregroundStyle(Volt.gold)
                                .contentTransition(.numericText())
                                .padding(.bottom, 6)
                        }
                    }
                    .padding(.horizontal, 20)
                    .appearIn(0)

                    SegmentedTabs(items: ["All", "Favorites", "Played", "New"], selection: Binding(
                        get: { filter },
                        set: { next in
                            guard next != filter else { return }
                            filter = next
                            selectedID = nil
                            drag = 0
                        }
                    ))
                    .padding(.horizontal, 20)
                    .zIndex(1)

                    if slots.isEmpty {
                        Text("Nothing here yet")
                            .foregroundStyle(Volt.text3)
                            .frame(maxWidth: .infinity)
                            .frame(height: 400)
                    } else {
                        thumbStrip(slots, current: index)
                            .zIndex(1)

                        deck(slots, current: index)
                            .frame(minHeight: 500)
                            .overlay {
                                ScrollContentPan(direction: .horizontal, enabled: slots.count > 1) { event in
                                    handlePan(event, slots: slots)
                                }
                            }
                            .padding(.horizontal, 22)

                        HStack(spacing: 30) {
                            roundButton("arrow.uturn.left") { step(-1, slots) }
                            Text("Swipe to browse")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Volt.text3)
                            roundButton("arrow.uturn.right") { step(1, slots) }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.top, 8)
                .padding(.bottom, 120)
            }
            .voltScreen()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { MachineDetailView(slotID: $0) }
            .fullScreenCover(item: $previewSlot) { MachinePreviewView(slot: $0) }
            .onChange(of: slots.map(\.id)) { old, new in
                guard let selectedID, !new.contains(selectedID) else { return }
                let prior = old.firstIndex(of: selectedID) ?? 0
                self.selectedID = new.isEmpty ? nil : new[min(prior, new.count - 1)]
                drag = 0
            }
            .sensoryFeedback(.selection, trigger: selectedID)
        }
    }

    private func currentIndex(_ slots: [Slot]) -> Int {
        slots.firstIndex { $0.id == selectedID } ?? 0
    }

    private func deck(_ slots: [Slot], current: Int) -> some View {
        ZStack {
            ForEach(Array((0..<min(3, slots.count)).reversed()), id: \.self) { depth in
                let slot = slots[(current + depth) % slots.count]
                let isTop = depth == 0
                let d = CGFloat(depth)
                let lift: CGFloat = isTop ? 0 : min(abs(drag) / 3000, 0.06)
                let tilt: Double = isTop ? Double(drag) / 18 : Double(depth) * (depth % 2 == 0 ? 2.0 : -2.0)
                MachineDeckCard(slot: slot,
                                onPreview: { previewSlot = slot },
                                onDetails: { path.append(slot.id) })
                    .id(slot.id)
                    .scaleEffect(1 - d * 0.06 + lift)
                    .offset(y: d * 22)
                    .offset(x: isTop ? drag : 0)
                    .rotationEffect(.degrees(tilt), anchor: .bottom)
                    .brightness(isTop ? 0 : -0.12 * Double(depth))
                    .allowsHitTesting(isTop)
                    .zIndex(Double(3 - depth))
            }
        }
    }

    private func handlePan(_ event: ScrollContentPan.Event, slots: [Slot]) {
        switch event {
        case .changed(_, _, let translation):
            drag = translation.x
        case .ended(let translation, let velocity):
            if abs(translation.x) >= 52 || (abs(translation.x) >= 18 && abs(velocity.x) >= 450) {
                step(translation.x < 0 ? 1 : -1, slots)
            } else {
                withAnimation(.spring) { drag = 0 }
            }
        case .cancelled:
            withAnimation(.spring) { drag = 0 }
        }
    }

    private func step(_ offset: Int, _ slots: [Slot]) {
        guard !slots.isEmpty else { return }
        let next = (currentIndex(slots) + offset + slots.count) % slots.count
        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
            selectedID = slots[next].id
            drag = 0
        }
    }

    private func roundButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Volt.goldLight)
                .frame(width: 46, height: 46)
                .overlay(Circle().strokeBorder(Volt.gold.opacity(0.4), lineWidth: 0.75))
        }
        .buttonStyle(.plain)
    }

    private func thumbStrip(_ slots: [Slot], current: Int) -> some View {
        let currentID = slots[current].id
        return ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 10) {
                    ForEach(slots) { slot in
                        let isCurrent = slot.id == currentID
                        Button {
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { selectedID = slot.id; drag = 0 }
                        } label: {
                            SlotThumb(slot: slot, size: 54)
                                .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(Volt.gold, lineWidth: isCurrent ? 2.5 : 0))
                                .scaleEffect(isCurrent ? 1.1 : 0.92)
                                .opacity(isCurrent ? 1 : 0.55)
                        }
                        .buttonStyle(.plain)
                        .id(slot.id)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
            }
            .onChange(of: currentID, initial: true) { _, id in
                withAnimation { proxy.scrollTo(id, anchor: .center) }
            }
        }
    }
}

/// One machine printed as a big collectible card.
struct MachineDeckCard: View {
    @Environment(AppStore.self) private var store
    let slot: Slot
    let onPreview: () -> Void
    let onDetails: () -> Void

    var body: some View {
        let p = store.prefs(for: slot.id)
        let shape = RoundedRectangle(cornerRadius: 30, style: .continuous)
        VStack(spacing: 0) {
            SlotCover(slot: slot)
                .frame(maxWidth: .infinity)
                .frame(height: 290)
                .clipped()
                .overlay(alignment: .topLeading) {
                    HStack(spacing: 6) {
                        Pill(text: slot.zone, icon: "mappin")
                            .background(RoundedRectangle(cornerRadius: 5).fill(Volt.ink.opacity(0.75)))
                        if slot.isNew {
                            Pill(text: "NEW", tint: Volt.gold)
                                .background(RoundedRectangle(cornerRadius: 5).fill(Volt.ink.opacity(0.75)))
                        }
                    }
                    .padding(14)
                }
                .overlay(alignment: .topTrailing) {
                    Button { store.updatePrefs(slot.id) { $0.favorite.toggle() } } label: {
                        Image(systemName: p.favorite ? "heart.fill" : "heart")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(p.favorite ? Volt.red : .white)
                            .symbolEffect(.bounce, value: p.favorite)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(.ultraThinMaterial))
                    }
                    .buttonStyle(.plain)
                    .padding(12)
                    .sensoryFeedback(.impact(weight: .light), trigger: p.favorite)
                }

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(slot.name)
                            .font(.system(.title2, design: .serif).weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(slot.studio.uppercased())
                            .font(.system(size: 10, weight: .heavy)).tracking(1.4)
                            .foregroundStyle(Volt.cyan)
                    }
                    Spacer()
                    if p.played {
                        Label("Played", systemImage: "checkmark.seal.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Volt.green)
                    }
                }
                HStack {
                    PassField(label: "RTP", value: String(format: "%.1f%%", slot.rtp))
                    Spacer()
                    VStack(alignment: .leading, spacing: 4) {
                        Text("VOLATILITY").font(.system(size: 9, weight: .heavy)).tracking(1.4).foregroundStyle(.white.opacity(0.45))
                        VolatilityMeter(level: slot.volatility.level)
                    }
                    Spacer()
                    PassField(label: "Layout", value: "\(slot.reels)×\(slot.rows)", alignment: .trailing)
                }
                ActionButtonRow(widths: [2, 3]) {
                    Button(action: onPreview) { Label("Preview", systemImage: "eye.fill") }
                        .buttonStyle(PrimaryButtonStyle(compact: true))
                    Button(action: onDetails) { Label("Guide", systemImage: "book.fill") }
                        .buttonStyle(SecondaryButtonStyle())
                }
            }
            .padding(16)
        }
        .background(LinearGradient(colors: [Volt.panel, Volt.ink], startPoint: .top, endPoint: .bottom))
        .clipShape(shape)
        .overlay(shape.strokeBorder(Volt.goldGradient.opacity(0.5), lineWidth: 0.75))
        .shadow(color: .black.opacity(0.5), radius: 18, y: 12)
    }
}

struct VolatilityMeter: View {
    let level: Int
    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...3, id: \.self) { i in
                Image(systemName: "bolt.fill")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(i <= level ? Volt.gold : Color.white.opacity(0.18))
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(Capsule().fill(Volt.gold.opacity(0.1)))
    }
}

// MARK: - Detail

struct MachineDetailView: View {
    @Environment(AppStore.self) private var store
    let slotID: String
    @State private var preview = false
    @State private var logSession = false
    @State private var note = ""

    var body: some View {
        let slot = SlotCatalog.slot(slotID)
        let p = store.prefs(for: slotID)
        let mine = store.sessions(for: slotID)
        let stats = Stats(mine)

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                stretchyHeader(slot)

                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Pill(text: slot.zone, icon: "mappin")
                            if slot.isNew { Pill(text: "NEW", tint: Volt.gold) }
                            if p.played { Pill(text: "Played", icon: "checkmark", tint: Volt.green) }
                        }
                        Text(slot.name)
                            .font(.system(size: 32, weight: .semibold, design: .serif))
                            .foregroundStyle(.white)
                        Text(slot.studio.uppercased())
                            .font(.system(size: 12, weight: .heavy)).tracking(1.5)
                            .foregroundStyle(Volt.cyan)
                        Text(slot.tagline).font(.subheadline).foregroundStyle(Volt.text2)
                    }
                    .appearIn(0.05)

                    ActionButtonRow(widths: [2, 1]) {
                        Button { preview = true } label: { Label("Preview", systemImage: "eye.fill") }
                            .buttonStyle(PrimaryButtonStyle())
                        Button { logSession = true } label: { Label("Log", systemImage: "plus") }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                    .appearIn(0.1)

                    ActionButtonRow {
                        toggle(p.favorite ? "Favorite" : "Add to favorites", icon: p.favorite ? "heart.fill" : "heart",
                               on: p.favorite, color: Volt.red) { store.updatePrefs(slotID) { $0.favorite.toggle() } }
                        toggle(p.played ? "Played" : "Mark as played", icon: p.played ? "checkmark.circle.fill" : "circle",
                               on: p.played, color: Volt.green) { store.updatePrefs(slotID) { $0.played.toggle() } }
                    }
                    .appearIn(0.14)

                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "At a glance")
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            glance("percent", "Return to player", String(format: "%.1f%%", slot.rtp))
                            glance("bolt.fill", "Volatility", slot.volatility.title)
                            glance("trophy.fill", "Max win", "x\(Fmt.grouped(slot.maxWin))")
                            glance("square.grid.3x3.fill", "Layout", "\(slot.reels) × \(slot.rows)")
                            glance("dollarsign.circle.fill", "Min bet", Fmt.money(slot.minBet).replacingOccurrences(of: "$0", with: "$0") + (slot.minBet < 1 ? String(format: ".%02d", Int((slot.minBet * 100).rounded()) % 100) : ""))
                            glance("mappin.and.ellipse", "Location", slot.zone)
                        }
                    }
                    .appearIn(0.18)

                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "How it plays")
                        Text(slot.howItPlays)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                        FlowChips(items: slot.features)
                    }
                    .voltCard()
                    .appearIn(0.22)

                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Your rating")
                        StarRating(rating: p.rating, size: 30) { r in store.updatePrefs(slotID) { $0.rating = r } }
                            .sensoryFeedback(.impact(weight: .light), trigger: p.rating)
                    }
                    .voltCard()
                    .appearIn(0.26)

                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Your history here")
                        if mine.isEmpty {
                            Text("No sessions logged on this machine yet.")
                                .font(.subheadline).foregroundStyle(Volt.text3)
                        } else {
                            HStack(spacing: 0) {
                                miniStat("Sessions", "\(stats.count)")
                                miniStat("Time", Fmt.duration(stats.minutes))
                                miniStat("Net", Fmt.money(stats.net, signed: true), color: Volt.result(stats.net))
                            }
                        }
                    }
                    .voltCard()
                    .appearIn(0.3)

                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Personal notes")
                        TextField("Observations, limits, impressions…", text: $note, axis: .vertical)
                            .lineLimit(3...8)
                            .foregroundStyle(.white)
                            .onChange(of: note) { _, v in store.updatePrefs(slotID) { $0.note = v } }
                    }
                    .voltCard()
                    .appearIn(0.34)
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
                .padding(.bottom, 110)
            }
        }
        .ignoresSafeArea(edges: .top)
        .voltScreen()
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear { note = p.note }
        .fullScreenCover(isPresented: $preview) { MachinePreviewView(slot: slot) }
        .sheet(isPresented: $logSession) { SessionFormView(preselectedSlot: slotID) }
    }

    private func stretchyHeader(_ slot: Slot) -> some View {
        GeometryReader { g in
            let minY = g.frame(in: .scrollView).minY
            let stretch = max(0, minY)
            SlotCover(slot: slot)
                .frame(width: g.size.width, height: g.size.height + stretch)
                .overlay(LinearGradient(colors: [.clear, .clear, Volt.ink.opacity(0.85)], startPoint: .top, endPoint: .bottom))
                .offset(y: -stretch + (minY < 0 ? -minY * 0.4 : 0))
        }
        .aspectRatio(1, contentMode: .fit)
        .clipped()
    }

    private func toggle(_ title: String, icon: String, on: Bool, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(on ? .white : color)
                .contentTransition(.symbolEffect(.replace))
                .multilineTextAlignment(.center)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 44, maxHeight: .infinity)
                .contentShape(Capsule())
                .background(Capsule().fill(on ? color.opacity(0.9) : color.opacity(0.12)))
                .overlay(Capsule().strokeBorder(color.opacity(0.5), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: on)
        .sensoryFeedback(.impact(weight: .light), trigger: on)
    }

    private func glance(_ icon: String, _ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Volt.cyan)
            Text(value)
                .font(.system(.headline, design: .serif).weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label).font(.caption2).foregroundStyle(Volt.text3)
        }
        .voltCard(padding: 12, radius: 16)
    }

    private func miniStat(_ label: String, _ value: String, color: Color = .white) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(.headline, design: .serif).weight(.semibold)).foregroundStyle(color)
            Text(label.uppercased()).font(.system(size: 9, weight: .heavy)).tracking(1.2).foregroundStyle(Volt.text3)
        }
        .frame(maxWidth: .infinity)
    }
}

struct FlowChips: View {
    let items: [String]
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { chips }
            VStack(alignment: .leading, spacing: 8) { chips }
        }
    }
    private var chips: some View {
        ForEach(items, id: \.self) { f in
            Text(f)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Capsule().fill(Volt.electric.opacity(0.15)))
                .overlay(Capsule().strokeBorder(Volt.electric.opacity(0.4), lineWidth: 1))
        }
    }
}
