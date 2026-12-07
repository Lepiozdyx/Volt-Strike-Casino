import SwiftUI
import EventKit
import EventKitUI

struct EventsView: View {
    @Environment(AppStore.self) private var store
    @State private var month = Calendar.current.dateInterval(of: .month, for: .now)?.start ?? .now
    @State private var selectedDay: Date?
    @State private var open: ClubEvent?
    @State private var direction = 1

    private let cal = Calendar.current

    private var monthEvents: [ClubEvent] {
        EventCatalog.all.filter { cal.isDate($0.date, equalTo: month, toGranularity: .month) }
            .sorted { $0.date < $1.date }
    }

    private var shown: [ClubEvent] {
        guard let selectedDay else { return monthEvents }
        return monthEvents.filter { cal.isDate($0.date, inSameDayAs: selectedDay) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow(text: "What's on")
                    Text("Events")
                        .font(.system(size: 34, weight: .semibold, design: .serif))
                        .foregroundStyle(.white)
                }
                .appearIn(0)

                MonthGrid(month: month, events: monthEvents, selected: $selectedDay,
                          registered: Set(store.loyalty.registrations.map(\.eventID))) { step in
                    direction = step
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                        month = cal.date(byAdding: .month, value: step, to: month) ?? month
                        selectedDay = nil
                    }
                }
                .appearIn(0.05)

                legend.appearIn(0.08)

                HStack {
                    Text(selectedDay.map { Fmt.date($0) } ?? Fmt.month(month))
                        .font(.system(.title3, design: .serif).weight(.bold))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                    Spacer()
                    if selectedDay != nil {
                        Button("Show month") { withAnimation { selectedDay = nil } }
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Volt.cyan)
                    }
                }

                if shown.isEmpty {
                    Text("No events on this date.")
                        .font(.subheadline).foregroundStyle(Volt.text3)
                        .frame(maxWidth: .infinity).padding(.vertical, 24)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(shown) { e in
                            Button { open = e } label: {
                                EventRow(event: e, registered: store.registration(for: e) != nil,
                                         eligible: (store.currentUser?.tier ?? .spark) >= e.requiredTier)
                            }
                            .buttonStyle(.plain)
                            .transition(.asymmetric(insertion: .move(edge: direction > 0 ? .trailing : .leading).combined(with: .opacity),
                                                    removal: .opacity))
                        }
                    }
                }
                FootNote()
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 120)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: selectedDay)
        }
        .voltScreen()
        .toolbarBackground(.hidden, for: .navigationBar)
        .sheet(item: $open) { EventDetailView(event: $0) }
    }

    private var legend: some View {
        HStack(spacing: 14) {
            ForEach([("Open", Volt.ok), ("Few spots / Waitlist", Volt.warn), ("Invite only", Volt.coral)], id: \.0) { t, c in
                HStack(spacing: 5) {
                    Circle().fill(c).frame(width: 6, height: 6)
                    Text(t).font(.caption2.weight(.semibold)).foregroundStyle(Volt.text3)
                }
            }
        }
    }
}

// MARK: - Calendar grid

struct MonthGrid: View {
    let month: Date
    let events: [ClubEvent]
    @Binding var selected: Date?
    let registered: Set<String>
    let onStep: (Int) -> Void

    private var cal: Calendar { Calendar.current }

    private var days: [Date?] {
        guard let range = cal.range(of: .day, in: .month, for: month) else { return [] }
        let first = cal.component(.weekday, from: month)
        let lead = (first - cal.firstWeekday + 7) % 7
        return Array(repeating: nil, count: lead) + range.map { cal.date(byAdding: .day, value: $0 - 1, to: month) }
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Button { onStep(-1) } label: { Image(systemName: "chevron.left") }
                Spacer()
                Text(Fmt.month(month).uppercased())
                    .font(.system(size: 13, weight: .heavy)).tracking(2)
                    .foregroundStyle(Volt.goldLight)
                    .contentTransition(.numericText())
                Spacer()
                Button { onStep(1) } label: { Image(systemName: "chevron.right") }
            }
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)

            let symbols = cal.veryShortWeekdaySymbols
            let ordered = Array(symbols[(cal.firstWeekday - 1)...] + symbols[..<(cal.firstWeekday - 1)])
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                ForEach(Array(ordered.enumerated()), id: \.offset) { _, s in
                    Text(s).font(.system(size: 10, weight: .heavy)).foregroundStyle(Volt.text3)
                }
                ForEach(Array(days.enumerated()), id: \.offset) { _, d in
                    if let d { cell(d) } else { Color.clear.frame(height: 42) }
                }
            }
            .id(month)
            .transition(.opacity)
        }
        .voltCard()
        .sensoryFeedback(.selection, trigger: selected)
    }

    private func cell(_ d: Date) -> some View {
        let dayEvents = events.filter { cal.isDate($0.date, inSameDayAs: d) }
        let isSel = selected.map { cal.isDate($0, inSameDayAs: d) } ?? false
        let today = cal.isDateInToday(d)
        let past = d < cal.startOfDay(for: .now)
        return Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { selected = isSel ? nil : d }
        } label: {
            VStack(spacing: 4) {
                Text("\(cal.component(.day, from: d))")
                    .font(.system(size: 15, weight: today || isSel ? .bold : .medium, design: .serif).monospacedDigit())
                    .foregroundStyle(isSel ? Volt.ink : past ? Volt.text3 : .white)
                HStack(spacing: 3) {
                    ForEach(dayEvents.prefix(3)) { e in
                        Circle()
                            .fill(isSel ? Volt.ink : e.status.color)
                            .frame(width: 5, height: 5)
                            .overlay { if registered.contains(e.id) { Circle().stroke(isSel ? Volt.ink : .white, lineWidth: 1).frame(width: 8, height: 8) } }
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background {
                if isSel {
                    RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Volt.goldGradient)
                } else if today {
                    RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Volt.gold.opacity(0.6), lineWidth: 0.75)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(dayEvents.isEmpty && !isSel)
    }
}

// MARK: - Event row

struct EventBanner: View {
    let event: ClubEvent
    var height: CGFloat = 110
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: [event.colors[0].opacity(0.55), event.colors[1].opacity(0.35), Volt.navy],
                           startPoint: .topTrailing, endPoint: .bottomLeading)
            Image(systemName: event.icon)
                .font(.system(size: height * 0.62, weight: .semibold))
                .foregroundStyle(event.colors[0].opacity(0.28))
                .rotationEffect(.degrees(-10))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                .offset(x: 16, y: 10)
            VStack(alignment: .leading, spacing: 0) {
                Text(event.date.formatted(.dateTime.day().locale(Fmt.locale)))
                    .font(.system(size: 30, weight: .semibold, design: .serif).monospacedDigit())
                Text(event.date.formatted(.dateTime.month(.abbreviated).locale(Fmt.locale)).uppercased())
                    .font(.system(size: 10, weight: .heavy)).tracking(1.6)
            }
            .foregroundStyle(.white)
            .padding(12)
        }
        .frame(height: height)
        .clipped()
    }
}

struct EventRow: View {
    let event: ClubEvent
    let registered: Bool
    let eligible: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            EventBanner(event: event)
                .overlay(alignment: .topTrailing) {
                    Pill(text: registered ? "Registered" : event.status.title,
                         icon: registered ? "checkmark.seal.fill" : nil,
                         tint: registered ? Volt.cyan : event.status.color)
                        .background(RoundedRectangle(cornerRadius: 5).fill(Volt.ink.opacity(0.6)))
                        .padding(10)
                }
            VStack(alignment: .leading, spacing: 6) {
                Text(event.title).font(.system(.headline, design: .serif)).foregroundStyle(.white)
                HStack(spacing: 12) {
                    Label(event.date.formatted(.dateTime.weekday(.abbreviated).hour().minute().locale(Fmt.locale)), systemImage: "clock")
                    Label(event.location, systemImage: "mappin")
                        .lineLimit(1)
                }
                .font(.caption.monospacedDigit())
                .foregroundStyle(Volt.text2)
                HStack(spacing: 8) {
                    Pill(text: event.costText, icon: "ticket.fill", tint: Volt.gold)
                    Pill(text: "\(event.requiredTier.title)+", icon: event.requiredTier.symbol, tint: eligible ? Volt.cyan : Volt.text3)
                    if !eligible {
                        Text("Tier required").font(.caption2.weight(.semibold)).foregroundStyle(Volt.text3)
                    }
                }
            }
            .padding(14)
        }
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Volt.panel.opacity(0.55)))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75))
    }
}

// MARK: - Detail & registration

struct EventDetailView: View {
    @Environment(AppStore.self) private var store
    let event: ClubEvent
    @State private var error: String?
    @State private var errorTick = 0
    @State private var showPass = false
    @State private var confirmCancel = false

    var body: some View {
        let reg = store.registration(for: event)
        let tier = store.currentUser?.tier ?? .spark
        let eligible = tier >= event.requiredTier
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                EventBanner(event: event, height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow(text: event.tagline)
                    Text(event.title).font(.system(size: 28, weight: .semibold, design: .serif)).foregroundStyle(.white)
                    Pill(text: event.status.title, tint: event.status.color)
                }

                VStack(spacing: 0) {
                    info("calendar", "Date", event.date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Fmt.locale)))
                    info("clock", "Time", event.date.formatted(.dateTime.hour().minute().locale(Fmt.locale)) + " – " + event.end.formatted(.dateTime.hour().minute().locale(Fmt.locale)))
                    info("mappin.and.ellipse", "Location", event.location)
                    info("ticket", "Cost", event.costText)
                    info(event.requiredTier.symbol, "Required tier", "\(event.requiredTier.title) and above", last: true)
                }
                .voltCard(padding: 4)

                Text(event.about).font(.subheadline).foregroundStyle(Volt.text2)

                if let error {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.semibold)).foregroundStyle(Volt.coral)
                        .modifier(ShakeEffect(animatableData: CGFloat(errorTick)))
                }

                if let reg {
                    Button { showPass = true } label: {
                        Label(reg.waitlisted ? "On the waitlist · show QR" : "Registered · show QR", systemImage: "qrcode")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    Button("Cancel registration") { confirmCancel = true }
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Volt.coral)
                        .frame(maxWidth: .infinity)
                } else {
                    Button {
                        do {
                            try store.register(for: event)
                            error = nil
                            showPass = true
                        } catch {
                            self.error = error.localizedDescription
                            withAnimation(.linear(duration: 0.4)) { errorTick += 1 }
                        }
                    } label: {
                        Text(!eligible ? (event.status == .inviteOnly ? "Invite only" : "\(event.requiredTier.title) tier required")
                             : event.status == .waitlist ? "Join waitlist" : "Register")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .opacity(eligible ? 1 : 0.5)
                    if !eligible {
                        Text("You're \(tier.title). Confirm more visits to reach \(event.requiredTier.title).")
                            .font(.caption).foregroundStyle(Volt.text3)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(20)
        }
        .background(Volt.navy.ignoresSafeArea())
        .presentationDragIndicator(.visible)
        .sensoryFeedback(.error, trigger: errorTick)
        .sensoryFeedback(.success, trigger: reg != nil) { _, new in new }
        .sheet(isPresented: $showPass) {
            if let reg = store.registration(for: event) { EventPassView(event: event, registration: reg) }
        }
        .confirmationDialog("Cancel your registration?", isPresented: $confirmCancel, titleVisibility: .visible) {
            Button("Cancel registration", role: .destructive) { withAnimation { store.cancelRegistration(event) } }
        }
    }

    private func info(_ icon: String, _ label: String, _ value: String, last: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundStyle(Volt.gold).frame(width: 22)
                Text(label).foregroundStyle(Volt.text3)
                Spacer()
                Text(value).foregroundStyle(.white).multilineTextAlignment(.trailing)
            }
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            if !last { Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 46) }
        }
    }
}

struct EventPassView: View {
    let event: ClubEvent
    let registration: EventRegistration
    @State private var addToCalendar = false

    var body: some View {
        QRPassView(eyebrow: registration.waitlisted ? "Waitlist pass" : "Entry pass",
                   title: event.title, code: registration.code,
                   payload: "VOLTCLUB|EVENT|\(event.id)|\(registration.code)",
                   validity: event.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute().locale(Fmt.locale)),
                   validityColor: registration.waitlisted ? Volt.warn : Volt.ok,
                   stepsTitle: "How to enter",
                   steps: registration.waitlisted
                       ? ["You're on the waitlist — we'll notify you if a seat opens."] + event.howTo
                       : event.howTo,
                   terms: nil,
                   extra: AnyView(
                       Button { addToCalendar = true } label: { Label("Add to Calendar", systemImage: "calendar.badge.plus") }
                           .buttonStyle(SecondaryButtonStyle())
                   ))
        .sheet(isPresented: $addToCalendar) {
            CalendarEditor(event: event).ignoresSafeArea()
        }
    }
}

struct CalendarEditor: UIViewControllerRepresentable {
    let event: ClubEvent
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(dismiss: { dismiss() }) }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let e = EKEvent(eventStore: store)
        e.title = event.title
        e.startDate = event.date
        e.endDate = event.end
        e.location = "\(event.location), \(Venue.name), \(Venue.address)"
        e.notes = event.about
        let vc = EKEventEditViewController()
        vc.eventStore = store
        vc.event = e
        vc.editViewDelegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ vc: EKEventEditViewController, context: Context) {}

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let dismiss: () -> Void
        init(dismiss: @escaping () -> Void) { self.dismiss = dismiss }
        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            dismiss()
        }
    }
}
