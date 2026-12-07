import Foundation
import Observation
import CryptoKit

enum AuthError: LocalizedError {
    case emptyName, badEmail, shortPassword, passwordMismatch, underage, rulesNotAccepted, emailTaken, wrongCredentials
    case fixedPassword, storageUnavailable, noActiveAccount

    var errorDescription: String? {
        switch self {
        case .emptyName: "Please enter your name."
        case .badEmail: "Please check your email address."
        case .shortPassword: "Password must be at least 6 characters."
        case .passwordMismatch: "Passwords don't match."
        case .underage: "You must be 18 or older to register."
        case .rulesNotAccepted: "Please accept the club rules."
        case .emailTaken: "This email is already registered."
        case .wrongCredentials: "Incorrect email or password."
        case .fixedPassword: "The App Review profile uses a fixed password."
        case .storageUnavailable: "Your changes couldn't be saved. Please try again."
        case .noActiveAccount: "Please sign in again."
        }
    }
}

enum VisitError: LocalizedError {
    case invalidCode, alreadyConfirmed
    var errorDescription: String? {
        switch self {
        case .invalidCode: "Invalid visit code. Ask the floor host for today's code."
        case .alreadyConfirmed: "Today's visit is already confirmed. See you tomorrow!"
        }
    }
}

@MainActor
@Observable
final class AppStore {
    private var snapshot = AccountSnapshot()
    private var storageAvailable = true
    private(set) var currentUserID: UUID?
    private(set) var showRegistrationAfterDeletion = false

    private let storage = AccountStorage()
    private let currentUserKey = "vc.currentUser"
    private static let reviewEmail = "review@volt.com"
    private static let reviewPassword = "review99"

    init() {
        do {
            snapshot = try storage.load()
        } catch {
            storageAvailable = false
        }
        if let raw = UserDefaults.standard.string(forKey: currentUserKey),
           let id = UUID(uuidString: raw),
           snapshot.users.contains(where: { $0.id == id }) {
            currentUserID = id
        }
        #if DEBUG
        // Optional screenshot fixture. Only populate its own account.
        if ProcessInfo.processInfo.arguments.contains("-demoUser"), currentUserID == nil {
            let email = "demo@voltclub.app"
            if (try? login(email: email, password: "volt1234")) == nil {
                let birth = Calendar.current.date(byAdding: .year, value: -30, to: .now) ?? .now
                if (try? register(name: "Alex Morgan", email: email, phone: "",
                                  birthDate: birth, password: "volt1234", confirm: "volt1234", acceptedRules: true)) != nil {
                    seedDemoData()
                }
            }
        }
        #endif
    }

    // MARK: Current user

    var currentUser: UserAccount? {
        guard let currentUserID else { return nil }
        return snapshot.users.first { $0.id == currentUserID }
    }

    var mySessions: [GameSession] {
        guard let currentUserID else { return [] }
        return snapshot.sessions.filter { $0.userID == currentUserID }.sorted { $0.date > $1.date }
    }

    func sessions(for slotID: String) -> [GameSession] {
        mySessions.filter { $0.slotID == slotID }
    }

    // MARK: Auth

    func register(name: String, email: String, phone: String, birthDate: Date,
                  password: String, confirm: String, acceptedRules: Bool) throws {
        let name = name.trimmingCharacters(in: .whitespaces)
        let email = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard !name.isEmpty else { throw AuthError.emptyName }
        guard email.contains("@"), email.contains(".") else { throw AuthError.badEmail }
        guard password.count >= 6 else { throw AuthError.shortPassword }
        guard password == confirm else { throw AuthError.passwordMismatch }
        let age = Calendar.current.dateComponents([.year], from: birthDate, to: .now).year ?? 0
        guard age >= 18 else { throw AuthError.underage }
        guard acceptedRules else { throw AuthError.rulesNotAccepted }
        guard email != Self.reviewEmail, !snapshot.users.contains(where: { $0.email == email }) else {
            throw AuthError.emailTaken
        }
        let user = Self.makeUser(name: name, email: email, phone: phone, birthDate: birthDate, password: password)
        try commit { $0.users.append(user) }
        setCurrent(user.id)
    }

    func login(email: String, password: String) throws {
        guard storageAvailable else { throw AuthError.storageUnavailable }
        let email = email.trimmingCharacters(in: .whitespaces).lowercased()
        let hash = Self.hash(password, salt: email)
        if let user = snapshot.users.first(where: { $0.email == email && $0.passwordHash == hash }) {
            setCurrent(user.id)
            return
        }
        guard email == Self.reviewEmail, password == Self.reviewPassword else {
            throw AuthError.wrongCredentials
        }
        let birthDate = Calendar.current.date(byAdding: .year, value: -30, to: .now) ?? .now
        var user = Self.makeUser(name: "App Reviewer", email: email, phone: "", birthDate: birthDate, password: password)
        user.isReviewProfile = true
        try commit { $0.users.append(user) }
        setCurrent(user.id)
    }

    func logout() { setCurrent(nil) }

    func deleteCurrentAccount() throws {
        guard let id = currentUserID else { throw AuthError.noActiveAccount }
        do {
            try storage.removeLegacy(afterSaving: snapshot)
        } catch {
            throw AuthError.storageUnavailable
        }
        try commit { data in
            data.users.removeAll { $0.id == id }
            data.sessions.removeAll { $0.userID == id }
            data.prefs = data.prefs.filter { !$0.key.hasPrefix(id.uuidString + "|") }
            data.loyaltyByUser?.removeValue(forKey: id)
        }
        setCurrent(nil, showRegistration: true)
    }

    func changePassword(current: String, new: String, confirm: String) throws {
        guard let i = snapshot.users.firstIndex(where: { $0.id == currentUserID }) else { throw AuthError.noActiveAccount }
        let user = snapshot.users[i]
        guard user.isReviewProfile != true else { throw AuthError.fixedPassword }
        guard user.passwordHash == Self.hash(current, salt: user.email) else { throw AuthError.wrongCredentials }
        guard new.count >= 6 else { throw AuthError.shortPassword }
        guard new == confirm else { throw AuthError.passwordMismatch }
        try commit { $0.users[i].passwordHash = Self.hash(new, salt: user.email) }
    }

    private func setCurrent(_ id: UUID?, showRegistration: Bool = false) {
        showRegistrationAfterDeletion = showRegistration
        currentUserID = id
        if let id {
            UserDefaults.standard.set(id.uuidString, forKey: currentUserKey)
        } else {
            UserDefaults.standard.removeObject(forKey: currentUserKey)
        }
    }

    private static func makeUser(name: String, email: String, phone: String, birthDate: Date, password: String) -> UserAccount {
        let digits = (0..<8).map { _ in String(Int.random(in: 0...9)) }.joined()
        let member = "VC " + digits.prefix(4) + " " + digits.suffix(4)
        return UserAccount(name: name, email: email, phone: phone, birthDate: birthDate,
                           passwordHash: hash(password, salt: email), memberNumber: member)
    }

    private static func hash(_ password: String, salt: String) -> String {
        SHA256.hash(data: Data((salt + "::" + password).utf8)).map { String(format: "%02x", $0) }.joined()
    }

    // MARK: Visits & tier

    /// Daily rotating visit code that the casino host gives to guests at the desk.
    /// In production this would be verified by the casino's server.
    static func visitCode(for date: Date = .now) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        let v = (((c.month ?? 1) * 31 + (c.day ?? 1)) * 7919 + (c.year ?? 2026) * 31) % 10000
        return String(format: "%04d", v)
    }

    var visitConfirmedToday: Bool {
        currentUser?.visits.contains { Calendar.current.isDateInToday($0.date) } ?? false
    }

    func confirmVisit(code: String) throws {
        guard let idx = snapshot.users.firstIndex(where: { $0.id == currentUserID }) else { throw AuthError.noActiveAccount }
        guard !visitConfirmedToday else { throw VisitError.alreadyConfirmed }
        guard code.trimmingCharacters(in: .whitespaces) == Self.visitCode() else { throw VisitError.invalidCode }
        try commit { $0.users[idx].visits.append(Visit(date: .now)) }
    }

    // MARK: Sessions and machine preferences

    func upsert(_ session: GameSession) {
        guard let currentUserID, session.userID == currentUserID else { return }
        try? commit { data in
            if let i = data.sessions.firstIndex(where: { $0.id == session.id }) {
                data.sessions[i] = session
            } else {
                data.sessions.append(session)
            }
            data.prefs[key(session.slotID), default: SlotPrefs()].played = true
        }
    }

    func delete(_ session: GameSession) {
        guard let currentUserID, session.userID == currentUserID else { return }
        try? commit { $0.sessions.removeAll { $0.id == session.id } }
    }

    private func key(_ slotID: String) -> String { "\(currentUserID?.uuidString ?? "-")|\(slotID)" }

    func prefs(for slotID: String) -> SlotPrefs { snapshot.prefs[key(slotID)] ?? SlotPrefs() }

    func updatePrefs(_ slotID: String, _ change: (inout SlotPrefs) -> Void) {
        guard currentUserID != nil else { return }
        try? commit { change(&$0.prefs[key(slotID), default: SlotPrefs()]) }
    }

    // MARK: Demo data (handy for screenshots)

    #if DEBUG
    func seedDemoData() {
        guard let uid = currentUserID, let idx = snapshot.users.firstIndex(where: { $0.id == uid }) else { return }
        var rng = SeededRandom(string: uid.uuidString)
        let slots = SlotCatalog.all
        let cal = Calendar.current
        try? commit { data in
            for i in 0..<16 {
                let daysAgo = Int(Double(i) * 4.3) + rng.int(3)
                let day = cal.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
                let date = cal.date(bySettingHour: 18 + rng.int(5), minute: [0, 15, 30, 45][rng.int(4)], second: 0, of: day) ?? day
                let slot = slots[[0, 1, 0, 3, 9, 4, 6, 0][rng.int(8)]]
                let budget = Double([50, 80, 100, 150, 200, 250][rng.int(6)])
                let factor = rng.next() < 0.42 ? 1 + rng.next() * 2.2 : rng.next() * 0.9
                let s = GameSession(userID: uid, date: date, slotID: slot.id,
                                    durationMinutes: 20 + rng.int(12) * 10,
                                    budget: budget, cashOut: (budget * factor).rounded())
                data.sessions.append(s)
                data.prefs[key(slot.id), default: SlotPrefs()].played = true
                if data.users[idx].visits.count < 12, !data.users[idx].visits.contains(where: { cal.isDate($0.date, inSameDayAs: date) }) {
                    data.users[idx].visits.append(Visit(date: date))
                }
            }
            data.prefs[key("volt-rush"), default: SlotPrefs()].favorite = true
            data.prefs[key("volt-rush"), default: SlotPrefs()].rating = 5
            data.prefs[key("volt-rush"), default: SlotPrefs()].note = "Best in the evening. I set a session limit and stick to it."
            data.prefs[key("storm-crown"), default: SlotPrefs()].favorite = true
            data.prefs[key("storm-crown"), default: SlotPrefs()].rating = 4
            data.prefs[key("golden-dynamo"), default: SlotPrefs()].rating = 5
            data.prefs[key("thunder-coins"), default: SlotPrefs()].rating = 3
            data.users[idx].visits.sort { $0.date < $1.date }
        }
        seedLoyaltyDemo()
    }
    #endif

    // MARK: Persistence

    var loyaltyByUser: [UUID: Loyalty] { snapshot.loyaltyByUser ?? [:] }

    func commit(_ update: (inout AccountSnapshot) -> Void) throws {
        guard storageAvailable else { throw AuthError.storageUnavailable }
        var next = snapshot
        update(&next)
        do {
            try storage.save(next)
        } catch {
            throw AuthError.storageUnavailable
        }
        snapshot = next
    }
}
