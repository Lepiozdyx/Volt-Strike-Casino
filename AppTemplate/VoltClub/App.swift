import QuartzCore
import SwiftUI

struct VoltClubApp: View {
    @State private var store = AppStore()

    var body: some View {
        RootView()
            .environment(store)
            .environment(\.locale, Locale(identifier: "en_US"))
            .preferredColorScheme(.dark)
            .tint(Volt.gold)
    }
}

struct RootView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        ZStack {
            if let user = store.currentUser {
                MainView()
                    .id(user.id)
                    .transition(.asymmetric(insertion: .scale(scale: 0.94).combined(with: .opacity), removal: .opacity))
            } else {
                AuthView(startInRegistration: store.showRegistrationAfterDeletion)
                    .id(store.showRegistrationAfterDeletion)
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.85), value: store.currentUserID)
    }
}

enum AppTab: Int, CaseIterable, Identifiable {
    case home, machines, scan, rewards, club
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .home: "Home"
        case .machines: "Machines"
        case .scan: "Scan"
        case .rewards: "Rewards"
        case .club: "Club"
        }
    }
    var icon: String {
        switch self {
        case .home: "bolt.horizontal.fill"
        case .machines: "rectangle.stack.fill"
        case .scan: "qrcode.viewfinder"
        case .rewards: "gift.fill"
        case .club: "creditcard.fill"
        }
    }
}

struct MainView: View {
    @State private var selectedTab: AppTab = .home
    @State private var displayedTab: AppTab = .home
    @State private var openedTabs: Set<AppTab> = [.home]
    @State private var firstOpen = TabFirstOpen()

    private var tabSelection: Binding<AppTab> {
        Binding(get: { selectedTab }, set: selectTab)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $displayedTab) {
                HomeView(tab: tabSelection).tag(AppTab.home)
                MachinesView().tag(AppTab.machines)
                ScannerView(isSelected: displayedTab == .scan).tag(AppTab.scan)
                RewardsView().tag(AppTab.rewards)
                ClubView().tag(AppTab.club)
            }
            VoltTabBar(selection: tabSelection)
        }
        .ignoresSafeArea(.keyboard)
        .onDisappear {
            firstOpen.cancel()
            selectedTab = displayedTab
        }
    }

    private func selectTab(_ tab: AppTab) {
        guard tab != selectedTab else { return }
        selectedTab = tab
        firstOpen.cancel()

        if openedTabs.contains(tab) {
            displayedTab = tab
        } else {
            firstOpen.afterTabBarFrame {
                openedTabs.insert(tab)
                displayedTab = tab
            }
        }
    }
}

@MainActor
private final class TabFirstOpen: NSObject {
    private var displayLink: CADisplayLink?
    private var openTab: (() -> Void)?
    private var didAllowTabBarFrame = false

    func afterTabBarFrame(_ openTab: @escaping () -> Void) {
        self.openTab = openTab
        didAllowTabBarFrame = false
        let link = CADisplayLink(target: self, selector: #selector(displayDidRefresh(_:)))
        displayLink = link
        link.add(to: .main, forMode: .common)
    }

    func cancel() {
        displayLink?.invalidate()
        displayLink = nil
        openTab = nil
    }

    @objc private func displayDidRefresh(_: CADisplayLink) {
        // Leave the first frame for the tab bar before building the destination.
        guard didAllowTabBarFrame else {
            didAllowTabBarFrame = true
            return
        }

        let openTab = openTab
        cancel()
        openTab?()
    }
}

struct VoltTabBar: View {
    @Binding var selection: AppTab
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 2) {
            ForEach(AppTab.allCases) { t in
                let on = selection == t
                if t == .scan {
                    Button {
                        selection = t
                    } label: {
                        Image(systemName: t.icon)
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(Volt.ink)
                            .symbolEffect(.bounce, value: on)
                            .frame(width: 54, height: 54)
                            .background(Circle().fill(Volt.goldGradient))
                            .overlay(Circle().strokeBorder(on ? Color.white.opacity(0.7) : .clear, lineWidth: 1.5))
                            .shadow(color: Volt.gold.opacity(on ? 0.55 : 0.25), radius: on ? 14 : 8)
                            .padding(.horizontal, 4)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Scan")
                } else {
                Button {
                    selection = t
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: t.icon)
                            .font(.system(size: 16, weight: .semibold))
                            .symbolEffect(.bounce, value: on)
                        if on {
                            Text(t.title)
                                .font(.system(size: 13, weight: .bold))
                                .fixedSize()
                                .transition(.scale(scale: 0.6).combined(with: .opacity))
                        }
                    }
                    .foregroundStyle(on ? Volt.goldLight : Volt.text3)
                    .frame(height: 48)
                    .frame(maxWidth: on ? .infinity : 54)
                    .background {
                        if on {
                            Capsule()
                                .fill(Volt.gold.opacity(0.14))
                                .overlay(Capsule().strokeBorder(Volt.gold.opacity(0.35), lineWidth: 0.75))
                                .matchedGeometryEffect(id: "pill", in: ns)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                }
            }
        }
        .padding(6)
        .background(Capsule().fill(.ultraThinMaterial))
        .background(Capsule().fill(Volt.ink.opacity(0.7)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75))
        .shadow(color: .black.opacity(0.5), radius: 20, y: 10)
        .padding(.horizontal, 22)
        .padding(.bottom, 4)
        .animation(.spring(response: 0.42, dampingFraction: 0.78), value: selection)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// Hides the system tab bar so only the custom one is shown.
extension View {
    func voltScreen() -> some View {
        self
            .toolbar(.hidden, for: .tabBar)
            .background(VoltBackground())
    }
}

// MARK: - Secondary screens reachable from Home and Club

enum Route: Hashable, CaseIterable {
    case events, journal, findUs, settings

    var title: String {
        switch self {
        case .events: "Events"
        case .journal: "Journal"
        case .findUs: "Find Us"
        case .settings: "Settings"
        }
    }
    var subtitle: String {
        switch self {
        case .events: "Calendar & registration"
        case .journal: "Your session log"
        case .findUs: "Map, hours, directions"
        case .settings: "Account, notifications"
        }
    }
    var icon: String {
        switch self {
        case .events: "calendar"
        case .journal: "list.bullet.rectangle.portrait"
        case .findUs: "map"
        case .settings: "gearshape"
        }
    }
}

extension View {
    func voltRoutes() -> some View {
        navigationDestination(for: Route.self) { r in
            switch r {
            case .events: EventsView()
            case .journal: JournalView().toolbarBackground(.hidden, for: .navigationBar)
            case .findUs: FindUsView()
            case .settings: SettingsView()
            }
        }
    }
}

struct ServicesGrid: View {
    let items: [Route]
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(items, id: \.self) { r in
                NavigationLink(value: r) {
                    VStack(alignment: .leading, spacing: 10) {
                        Image(systemName: r.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Volt.gold)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(r.title).font(.system(.subheadline, design: .serif).weight(.bold)).foregroundStyle(.white)
                            Text(r.subtitle).font(.caption2).foregroundStyle(Volt.text3).lineLimit(1)
                        }
                    }
                    .voltCard(padding: 14)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
