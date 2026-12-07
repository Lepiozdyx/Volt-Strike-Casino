import SwiftUI

struct WeeklyBonus: View {
    @Environment(AppStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var holdStartedAt: ContinuousClock.Instant?
    @State private var claimError: String?

    private let holdDuration = 3.0
    private var claimed: Bool { !store.weeklyBonusAvailable }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionHeader(title: "Weekly bonus")
                Pill(text: claimed ? "Claimed" : "1 left", icon: claimed ? "checkmark" : "sparkles",
                     tint: claimed ? Volt.text2 : Volt.ok)
            }
            card
            Text(claimed ? "Added to your balance. Next bonus: \(Fmt.date(store.nextWeeklyBonusDate))."
                         : "Hold the card for 3 seconds to claim your bonus.")
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(Volt.text3)
            if let claimError {
                Text(claimError).font(.caption).foregroundStyle(Volt.red)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { holdStartedAt = nil }
        }
        .onDisappear { holdStartedAt = nil }
        .sensoryFeedback(.success, trigger: claimed) { _, claimed in claimed }
    }

    private var card: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return ZStack {
            LinearGradient(colors: [Volt.deep, Volt.navy], startPoint: .topLeading, endPoint: .bottomTrailing)
            Rays(count: 24, color: Volt.gold.opacity(0.06))

            if claimed {
                prizeReveal.transition(.opacity)
            } else {
                if let holdStartedAt {
                    holdFill(since: holdStartedAt)
                }

                Image(systemName: "bolt.fill")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(Volt.goldGradient)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(shape)
                    .onLongPressGesture(minimumDuration: holdDuration, maximumDistance: 12, perform: claim) { pressing in
                        holdStartedAt = pressing && scenePhase == .active ? .now : nil
                        if holdStartedAt != nil { claimError = nil }
                    }
                    .transition(.opacity)
            }
        }
        .frame(height: 150)
        .clipShape(shape)
        .overlay(shape.strokeBorder(Volt.gold.opacity(0.4), lineWidth: 0.75).allowsHitTesting(false))
    }

    private func holdFill(since start: ContinuousClock.Instant) -> some View {
        TimelineView(.animation) { _ in
            let progress = min(start.duration(to: .now) / .seconds(holdDuration), 1)
            Canvas { context, size in
                let fill = CGRect(x: 0, y: 0, width: size.width * progress, height: size.height)
                context.fill(Path(fill), with: .color(Volt.gold.opacity(0.3)))
            }
        }
        .allowsHitTesting(false)
    }

    private var prizeReveal: some View {
        VStack(spacing: 2) {
            if let prize = store.loyalty.lastScratchPrize {
                Text("YOU WON")
                    .font(.system(size: 11, weight: .heavy)).tracking(2.5).foregroundStyle(Volt.goldLight.opacity(0.8))
                Text("+\(Fmt.grouped(prize))")
                    .font(.system(size: 54, weight: .semibold, design: .serif).monospacedDigit())
                    .foregroundStyle(Volt.goldGradient)
                Text("REWARD CREDITS")
                    .font(.system(size: 10, weight: .heavy)).tracking(1.8).foregroundStyle(Volt.text2)
            } else {
                Label("Bonus claimed", systemImage: "checkmark")
                    .font(.headline)
                    .foregroundStyle(Volt.goldLight)
            }
        }
    }

    private func claim() {
        holdStartedAt = nil
        guard scenePhase == .active, store.weeklyBonusAvailable else { return }
        do {
            try withAnimation(.easeOut(duration: 0.35)) {
                try store.claimWeeklyBonus()
            }
        } catch {
            claimError = error.localizedDescription
        }
    }
}
