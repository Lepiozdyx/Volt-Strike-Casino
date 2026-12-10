import SwiftUI

struct AuthView: View {
    @Environment(AppStore.self) private var store

    @State private var mode: Int
    @State private var name = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -25, to: .now) ?? .now
    @State private var password = ""
    @State private var confirm = ""
    @State private var acceptedRules = false
    @State private var error: String?
    @State private var shake: CGFloat = 0

    @State private var markIn = false
    @State private var textIn = false

    init(startInRegistration: Bool = false) {
        _mode = State(initialValue: startInRegistration ? 1 : 0)
    }

    private var isJoin: Bool { mode == 1 }

    var body: some View {
        ScrollView {
            VStack(spacing: isJoin ? 12 : 17) {
                hero.padding(.top, isJoin ? 10 : 24)

                VStack(spacing: 12) {
                    SegmentedTabs(items: ["Sign in", "Join the club"], selection: $mode)

                    VStack(spacing: 8) {
                        if isJoin {
                            VoltField(icon: "person.fill", placeholder: "Full name", text: $name)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        VoltField(icon: "envelope.fill", placeholder: "Email", text: $email, keyboard: .emailAddress)
                        if isJoin {
                            VoltField(icon: "phone.fill", placeholder: "Phone (optional)", text: $phone, keyboard: .phonePad)
                                .transition(.move(edge: .top).combined(with: .opacity))
                            HStack(spacing: 12) {
                                Image(systemName: "calendar").font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Volt.text3).frame(width: 20)
                                DatePicker("Date of birth", selection: $birthDate, in: ...Date.now, displayedComponents: .date)
                                    .foregroundStyle(Volt.text2)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.05)))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.08)))
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        VoltField(icon: "lock.fill", placeholder: "Password", text: $password, secure: true, contentType: isJoin ? .newPassword : .password)
                            .id(mode)
                        if isJoin {
                            VoltField(icon: "lock.rotation", placeholder: "Confirm password", text: $confirm, secure: true, contentType: .newPassword)
                                .transition(.move(edge: .top).combined(with: .opacity))
                            Button {
                                withAnimation(.spring(response: 0.3)) { acceptedRules.toggle() }
                            } label: {
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: acceptedRules ? "checkmark.circle.fill" : "circle")
                                        .font(.title3)
                                        .foregroundStyle(acceptedRules ? Volt.gold : Volt.text3)
                                        .contentTransition(.symbolEffect(.replace))
                                    Text("I am 18 or older and accept the club rules and the responsible gaming policy.")
                                        .font(.footnote)
                                        .foregroundStyle(Volt.text2)
                                        .multilineTextAlignment(.leading)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .buttonStyle(.plain)
                            .transition(.opacity)
                        }
                    }

                    if let error {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Volt.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .modifier(ShakeEffect(animatableData: shake))
                            .transition(.opacity)
                    }

                    Button(isJoin ? "Create membership" : "Sign in", action: submit)
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.top, 2)
                }
                .voltCard(padding: 14, radius: 26)
                .appearIn(0.5)

                if !isJoin {
                    HStack(spacing: 0) {
                        perk("qrcode", "Member QR")
                        perk("chart.line.uptrend.xyaxis", "Your stats")
                        perk("rectangle.stack.fill", "Floor guide")
                    }
                    .appearIn(0.65)
                }

                FootNote()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .frame(maxWidth: 460)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: mode)
        .background(VoltAuthBackground())
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.55).delay(0.35)) { markIn = true }
            withAnimation(.easeOut(duration: 0.6).delay(0.6)) { textIn = true }
        }
    }

    private var hero: some View {
        VStack(spacing: isJoin ? 4 : 10) {
            VoltLogo(size: isJoin ? 48 : 96)
                .scaleEffect(markIn ? 1 : 0.4)
                .opacity(markIn ? 1 : 0)
            VStack(spacing: 4) {
                Text("VOLT STRIKE")
                    .font(.system(size: isJoin ? 26 : 34, weight: .semibold, design: .serif))
                    .tracking(2)
                    .foregroundStyle(.white)
                if !isJoin {
                    Text("The members club of the casino floor")
                        .font(.subheadline)
                        .foregroundStyle(Volt.text2)
                }
            }
            .opacity(textIn ? 1 : 0)
            .offset(y: textIn ? 0 : 10)
        }
    }

    private func perk(_ icon: String, _ text: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Volt.electricGradient)
            Text(text).font(.caption.weight(.semibold)).foregroundStyle(Volt.text2)
        }
        .frame(maxWidth: .infinity)
    }

    private func submit() {
        hideKeyboard()
        do {
            if isJoin {
                try store.register(name: name, email: email, phone: phone, birthDate: birthDate,
                                   password: password, confirm: confirm, acceptedRules: acceptedRules)
            } else {
                try store.login(email: email, password: password)
            }
            error = nil
        } catch {
            withAnimation { self.error = error.localizedDescription }
            withAnimation(.linear(duration: 0.4)) { shake += 1 }
        }
    }
}
