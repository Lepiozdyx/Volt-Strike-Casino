import SwiftUI
import UserNotifications

struct SettingsView: View {
    @Environment(AppStore.self) private var store
    @State private var changing = false
    @State private var notifyDenied = false
    @State private var confirmSignOut = false
    @State private var confirmDeletion = false
    @State private var showDeletionError = false

    var body: some View {
        if let user = store.currentUser {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Settings")
                        .font(.system(size: 34, weight: .semibold, design: .serif))
                        .foregroundStyle(.white)

                    TierProgressCard(user: user, tierCredits: store.loyalty.tierCredits)

                    accountCard(user)

                    VStack(spacing: 0) {
                        if user.isReviewProfile != true {
                            Button { changing = true } label: {
                                row("key.fill", "Change password") { Image(systemName: "chevron.right").foregroundStyle(Volt.text3) }
                            }
                            .buttonStyle(.plain)
                            divider
                        }
                        row("bell.badge.fill", "Notifications") {
                            Toggle("", isOn: Binding(get: { store.loyalty.notificationsOn }, set: setNotifications))
                                .labelsHidden()
                                .tint(Volt.gold)
                        }
                    }
                    .voltCard(padding: 4)

                    if notifyDenied {
                        Text("Notifications are turned off for Volt Strike in iOS Settings.")
                            .font(.caption).foregroundStyle(Volt.warn)
                    }
                    Text("Notifications cover event reminders, waitlist updates and your weekly bonus.")
                        .font(.caption).foregroundStyle(Volt.text3)

                    accountDeletion
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 120)
            }
            .voltScreen()
            .toolbarBackground(.hidden, for: .navigationBar)
            .sheet(isPresented: $changing) { ChangePasswordView() }
            .confirmationDialog("Sign out of Volt Strike?", isPresented: $confirmSignOut, titleVisibility: .visible) {
                Button("Sign out", role: .destructive) { store.logout() }
            }
            .alert("Delete your account?", isPresented: $confirmDeletion) {
                Button("Cancel", role: .cancel) {}
                Button("Delete account", role: .destructive) {
                    do {
                        try store.deleteCurrentAccount()
                    } catch {
                        showDeletionError = true
                    }
                }
            } message: {
                Text("This permanently deletes your profile, visit and session history, favorite machines, event passes, credits and rewards from this device.")
            }
            .alert("Account couldn't be deleted", isPresented: $showDeletionError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Your account is still active. Please try again.")
            }
        }
    }

    private var accountDeletion: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Account deletion")
            Text("Permanently delete your account and its data from this device.")
                .font(.subheadline)
                .foregroundStyle(Volt.text2)
            Button(role: .destructive) { confirmDeletion = true } label: {
                Label("Delete account", systemImage: "trash")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Volt.red)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Volt.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .voltCard()
    }

    private func accountCard(_ user: UserAccount) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionHeader(title: "Account").padding(.horizontal, 12)
            row("person.fill", "Name") { accountValue(user.name) }
            row("envelope.fill", "Email") { accountValue(user.email) }
            if !user.phone.isEmpty {
                row("phone.fill", "Phone") { accountValue(user.phone) }
            }
            row("calendar", "Member since") { accountValue(Fmt.date(user.createdAt)) }
            row("number", "Member no.") { accountValue(user.memberNumber).monospacedDigit() }

            Button { confirmSignOut = true } label: {
                Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Volt.red)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .voltCard(padding: 9)
    }

    private func accountValue(_ value: String) -> some View {
        Text(value)
            .foregroundStyle(Volt.text2)
            .multilineTextAlignment(.trailing)
    }

    private var divider: some View { Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 46) }

    private func row<T: View>(_ icon: String, _ title: String, @ViewBuilder trailing: () -> T) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(Volt.gold).frame(width: 22)
            Text(title).foregroundStyle(.white)
            Spacer()
            trailing()
        }
        .font(.subheadline)
        .padding(.horizontal, 12)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }

    private func setNotifications(_ on: Bool) {
        guard on else { store.setNotifications(false); return }
        let userID = store.currentUserID
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                guard store.currentUserID == userID else { return }
                withAnimation {
                    store.setNotifications(granted)
                    notifyDenied = !granted
                }
            }
        }
    }
}

struct TierProgressCard: View {
    let user: UserAccount
    let tierCredits: Int
    @State private var fill = 0.0

    var body: some View {
        let tier = user.tier
        let progress = tier.progress(visits: user.visits.count)
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: tier.symbol)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(LinearGradient(colors: tier.colors, startPoint: .top, endPoint: .bottom))
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Color.white.opacity(0.05)))
                VStack(alignment: .leading, spacing: 2) {
                    Eyebrow(text: "Loyalty tier")
                    Text(tier.title).font(.system(size: 24, weight: .semibold, design: .serif)).foregroundStyle(.white)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Fmt.grouped(tierCredits)).font(.system(.title3, design: .serif).weight(.semibold).monospacedDigit()).foregroundStyle(Volt.cyan)
                    Text("TIER CREDITS").font(.system(size: 9, weight: .heavy)).tracking(1.2).foregroundStyle(Volt.text3)
                }
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.07))
                    Capsule().fill(LinearGradient(colors: tier.colors.reversed(), startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(6, g.size.width * fill))
                }
            }
            .frame(height: 5)
            if let next = tier.next {
                Text("\(next.threshold - user.visits.count) more confirmed visits to \(next.title)")
                    .font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(Volt.text2)
            } else {
                Text("Top tier reached — thank you for being a legend of the club.")
                    .font(.caption.weight(.semibold)).foregroundStyle(Volt.text2)
            }
            HStack(spacing: 4) {
                ForEach(Tier.allCases) { t in
                    Capsule().fill(t <= tier ? AnyShapeStyle(LinearGradient(colors: t.colors, startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(Color.white.opacity(0.08)))
                        .frame(height: 3)
                }
            }
            HStack {
                ForEach(Tier.allCases) { t in
                    Text(t.title).font(.system(size: 8, weight: .heavy)).foregroundStyle(t == tier ? Volt.goldLight : Volt.text3)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .voltCard()
        .onAppear { withAnimation(.spring(response: 1, dampingFraction: 0.85).delay(0.2)) { fill = progress } }
    }
}

struct ChangePasswordView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var current = ""
    @State private var new = ""
    @State private var confirm = ""
    @State private var error: String?
    @State private var done = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Change password").font(.system(size: 26, weight: .semibold, design: .serif)).foregroundStyle(.white)
                .padding(.top, 24)
            VoltField(icon: "lock", placeholder: "Current password", text: $current, secure: true)
            VoltField(icon: "key", placeholder: "New password", text: $new, secure: true)
            VoltField(icon: "key.fill", placeholder: "Repeat new password", text: $confirm, secure: true)
            if let error { Text(error).font(.footnote.weight(.semibold)).foregroundStyle(Volt.coral) }
            if done { Label("Password updated", systemImage: "checkmark.seal.fill").font(.footnote.weight(.semibold)).foregroundStyle(Volt.ok) }
            Button("Update password") {
                do {
                    try store.changePassword(current: current, new: new, confirm: confirm)
                    error = nil
                    withAnimation { done = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { dismiss() }
                } catch { self.error = error.localizedDescription }
            }
            .buttonStyle(PrimaryButtonStyle())
            Spacer()
        }
        .padding(20)
        .background(Volt.navy.ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .sensoryFeedback(.success, trigger: done)
    }
}
