import SwiftUI

struct JournalView: View {
    @Environment(AppStore.self) private var store
    @State private var filter = 0
    @State private var showNew = false
    @State private var editing: GameSession?

    private var filtered: [GameSession] {
        store.mySessions.filter {
            switch filter {
            case 1: $0.net > 0
            case 2: $0.net < 0
            default: true
            }
        }
    }

    private var groups: [(month: Date, items: [GameSession])] {
        let cal = Calendar.current
        let dict = Dictionary(grouping: filtered) { cal.dateInterval(of: .month, for: $0.date)?.start ?? $0.date }
        return dict.keys.sorted(by: >).map { ($0, dict[$0]!.sorted { $0.date > $1.date }) }
    }

    var body: some View {
        let thisMonth = Stats(store.mySessions.filter { Calendar.current.isDate($0.date, equalTo: .now, toGranularity: .month) })
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Eyebrow(text: "Play journal")
                        Text("Journal")
                            .font(.system(size: 34, weight: .semibold, design: .serif))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    Button { showNew = true } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .black))
                            .foregroundStyle(Volt.ink)
                            .frame(width: 52, height: 52)
                            .background(Circle().fill(Volt.goldGradient))
                    }
                }
                .appearIn(0)

                HStack(spacing: 0) {
                    summary("\(thisMonth.count)", "This month")
                    Rectangle().fill(Color.white.opacity(0.08)).frame(width: 1, height: 36)
                    summary(Fmt.duration(thisMonth.minutes), "Time")
                    Rectangle().fill(Color.white.opacity(0.08)).frame(width: 1, height: 36)
                    summary(Fmt.money(thisMonth.net, signed: true), "Net", color: Volt.result(thisMonth.net))
                }
                .voltCard(padding: 16, radius: 22)
                .appearIn(0.05)

                SegmentedTabs(items: ["All", "In profit", "At a loss"], selection: $filter)
                    .appearIn(0.1)

                if groups.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "list.bullet.rectangle.portrait")
                            .font(.system(size: 40)).foregroundStyle(Volt.goldGradient)
                        Text("Nothing logged here yet").font(.headline).foregroundStyle(.white)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 50)
                } else {
                    ForEach(groups, id: \.month) { g in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text(Fmt.month(g.month))
                                    .font(.system(.title3, design: .serif).weight(.bold))
                                    .foregroundStyle(.white)
                                Spacer()
                                let net = g.items.reduce(0) { $0 + $1.net }
                                Text(Fmt.money(net, signed: true))
                                    .font(.headline.weight(.bold))
                                    .foregroundStyle(Volt.result(net))
                            }
                            VStack(spacing: 0) {
                                ForEach(Array(g.items.enumerated()), id: \.element.id) { i, s in
                                    TimelineRow(session: s, isLast: i == g.items.count - 1)
                                        .onTapGesture { editing = s }
                                        .contextMenu {
                                            Button("Edit", systemImage: "pencil") { editing = s }
                                            Button("Delete", systemImage: "trash", role: .destructive) { withAnimation { store.delete(s) } }
                                        }
                                        .appearIn(min(0.12 + Double(i) * 0.05, 0.5))
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 120)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: filter)
        }
        .voltScreen()
        .sheet(isPresented: $showNew) { SessionFormView() }
        .sheet(item: $editing) { SessionFormView(existing: $0) }
    }

    private func summary(_ value: String, _ label: String, color: Color = .white) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(.title3, design: .serif).weight(.semibold))
                .foregroundStyle(color)
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(label.uppercased())
                .font(.system(size: 9, weight: .heavy)).tracking(1.4)
                .foregroundStyle(Volt.text3)
        }
        .frame(maxWidth: .infinity)
    }
}

struct TimelineRow: View {
    let session: GameSession
    let isLast: Bool

    var body: some View {
        let tint = Volt.result(session.net)
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Circle()
                    .fill(tint)
                    .frame(width: 12, height: 12)
                    .shadow(color: tint.opacity(0.8), radius: 5)
                    .padding(.top, 22)
                if !isLast {
                    Rectangle()
                        .fill(LinearGradient(colors: [Volt.electric.opacity(0.6), Volt.electric.opacity(0.1)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 2)
                }
            }
            .frame(width: 14)

            HStack(spacing: 12) {
                SlotThumb(slot: session.slot, size: 50)
                VStack(alignment: .leading, spacing: 5) {
                    Text(session.slot.name)
                        .font(.system(.headline, design: .serif))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(Fmt.dayTime(session.date))
                        .font(.caption).foregroundStyle(Volt.text3)
                    HStack(spacing: 6) {
                        Pill(text: Fmt.duration(session.durationMinutes), icon: "clock")
                        Pill(text: "Budget \(Fmt.money(session.budget))", tint: Volt.gold)
                    }
                }
                Spacer(minLength: 4)
                Text(Fmt.money(session.net, signed: true))
                    .font(.system(.title3, design: .serif).weight(.semibold))
                    .foregroundStyle(tint)
            }
            .voltCard(padding: 12, radius: 20)
            .padding(.bottom, 10)
        }
        .contentShape(Rectangle())
    }
}

struct SessionFormView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var existing: GameSession?
    var preselectedSlot: String?

    @State private var date = Date()
    @State private var slotID = SlotCatalog.all[0].id
    @State private var minutes: Double = 60
    @State private var budget = ""
    @State private var cashOut = ""
    @State private var note = ""
    @State private var loaded = false
    @State private var confirmDelete = false

    private func parse(_ s: String) -> Double? {
        Double(s.replacingOccurrences(of: ",", with: ".").filter { $0.isNumber || $0 == "." })
    }

    private var net: Double { (parse(cashOut) ?? 0) - (parse(budget) ?? 0) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 12) {
                        Eyebrow(text: "Machine")
                        ScrollViewReader { proxy in
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(SlotCatalog.all) { slot in
                                        let on = slot.id == slotID
                                        Button {
                                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { slotID = slot.id }
                                        } label: {
                                            VStack(spacing: 6) {
                                                SlotThumb(slot: slot, size: 76)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 76 * 0.24, style: .continuous)
                                                            .strokeBorder(on ? AnyShapeStyle(Volt.goldGradient) : AnyShapeStyle(Color.clear), lineWidth: 3)
                                                    )
                                                    .shadow(color: on ? Volt.gold.opacity(0.5) : .clear, radius: 10)
                                                Text(slot.name)
                                                    .font(.system(size: 11, weight: .semibold))
                                                    .foregroundStyle(on ? .white : Volt.text3)
                                                    .lineLimit(1)
                                                    .frame(width: 80)
                                            }
                                            .scaleEffect(on ? 1.05 : 0.95)
                                        }
                                        .buttonStyle(.plain)
                                        .id(slot.id)
                                    }
                                }
                                .padding(.vertical, 8)
                            }
                            .scrollClipDisabled()
                            .onAppear { proxy.scrollTo(slotID, anchor: .center) }
                        }
                        .sensoryFeedback(.selection, trigger: slotID)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Eyebrow(text: "When & how long")
                        DatePicker("Date & time", selection: $date, in: ...Date.now)
                            .foregroundStyle(.white)
                        Divider().overlay(Color.white.opacity(0.08))
                        HStack(alignment: .firstTextBaseline) {
                            Text("Duration").foregroundStyle(.white)
                            Spacer()
                            Text(Fmt.duration(Int(minutes)))
                                .font(.system(.title3, design: .serif).weight(.semibold))
                                .foregroundStyle(Volt.cyan)
                                .contentTransition(.numericText(value: minutes))
                                .animation(.snappy, value: minutes)
                        }
                        Slider(value: $minutes, in: 5...480, step: 5)
                            .tint(Volt.cyan)
                    }
                    .voltCard()

                    VStack(alignment: .leading, spacing: 14) {
                        Eyebrow(text: "Budget & result")
                        moneyField("Budget spent", text: $budget)
                        moneyField("Cash-out", text: $cashOut)
                        HStack {
                            Text("Result").foregroundStyle(Volt.text2)
                            Spacer()
                            Text(Fmt.money(net, signed: true))
                                .font(.system(size: 28, weight: .semibold, design: .serif))
                                .foregroundStyle(Volt.result(net))
                                .contentTransition(.numericText(value: net))
                                .animation(.snappy, value: net)
                        }
                        Text("Cash-out is what you left with at the end of the session.")
                            .font(.caption).foregroundStyle(Volt.text3)
                    }
                    .voltCard()

                    VStack(alignment: .leading, spacing: 10) {
                        Eyebrow(text: "Note")
                        TextField("How did it go?", text: $note, axis: .vertical)
                            .lineLimit(2...5)
                            .foregroundStyle(.white)
                    }
                    .voltCard()

                    Button(existing == nil ? "Save session" : "Save changes", action: save)
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(parse(budget) == nil)
                        .opacity(parse(budget) == nil ? 0.5 : 1)

                    if existing != nil {
                        Button("Delete session", role: .destructive) { confirmDelete = true }
                            .frame(maxWidth: .infinity)
                            .foregroundStyle(Volt.red)
                    }
                }
                .padding(18)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(VoltBackground())
            .navigationTitle(existing == nil ? "New session" : "Edit session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .confirmationDialog("Delete this session?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    if let existing { store.delete(existing) }
                    dismiss()
                }
            }
            .onAppear(perform: load)
        }
    }

    private func moneyField(_ title: String, text: Binding<String>) -> some View {
        HStack {
            Text(title).foregroundStyle(.white)
            Spacer()
            HStack(spacing: 2) {
                Text("$").foregroundStyle(Volt.text3)
                VoltTextInput(placeholder: "0", text: text, keyboard: .decimalPad,
                              font: .preferredFont(forTextStyle: .title3), alignment: .right, inputLabel: title)
                    .frame(maxWidth: 120)
            }
            .font(.system(.title3, design: .serif).weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let s = existing {
            date = s.date
            slotID = s.slotID
            minutes = Double(s.durationMinutes)
            budget = String(format: "%.0f", s.budget)
            cashOut = String(format: "%.0f", s.cashOut)
            note = s.note
        } else if let preselectedSlot {
            slotID = preselectedSlot
        }
    }

    private func save() {
        guard let uid = store.currentUserID, let b = parse(budget) else { return }
        var s = existing ?? GameSession(userID: uid, date: date, slotID: slotID, durationMinutes: Int(minutes), budget: b, cashOut: 0)
        s.date = date
        s.slotID = slotID
        s.durationMinutes = Int(minutes)
        s.budget = b
        s.cashOut = parse(cashOut) ?? 0
        s.note = note
        store.upsert(s)
        dismiss()
    }
}
