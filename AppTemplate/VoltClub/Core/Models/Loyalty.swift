import SwiftUI

enum ScanMode: String, Codable, CaseIterable, Identifiable {
    case slots, tables, dining
    var id: String { rawValue }

    var title: String {
        switch self {
        case .slots: "Slots"
        case .tables: "Tables"
        case .dining: "Dining & Retail"
        }
    }
    var short: String {
        switch self {
        case .slots: "Slots"
        case .tables: "Tables"
        case .dining: "Dining"
        }
    }
    var icon: String {
        switch self {
        case .slots: "square.grid.3x3.fill"
        case .tables: "suit.spade.fill"
        case .dining: "fork.knife"
        }
    }
    var hint: String {
        switch self {
        case .slots: "Scan the QR on the machine's service screen after you cash out."
        case .tables: "Enter the total you bought in for. The pit host confirms it."
        case .dining: "Scan the QR printed at the bottom of your receipt."
        }
    }
    var earns: String {
        switch self {
        case .slots: "1 Tier Credit per $5 · 1 Reward Credit per $10"
        case .tables: "1 Tier Credit per $5 · 1 Reward Credit per $20"
        case .dining: "1 Reward Credit per $2 spent"
        }
    }

    func credits(for amount: Double) -> (tier: Int, reward: Int) {
        switch self {
        case .slots: (Int(amount / 5), Int(amount / 10))
        case .tables: (Int(amount / 5), Int(amount / 20))
        case .dining: (0, Int(amount / 2))
        }
    }
}

struct ScanRecord: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var mode: ScanMode
    var detail: String
    var amount: Double
    var tierCredits: Int
    var rewardCredits: Int
}

// MARK: - Rewards

struct Reward: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let cost: Int
    let icon: String
    let category: String
    let validDays: Int
    let howTo: [String]
    let terms: String
    let tint: Color
}

struct Redemption: Codable, Identifiable, Hashable {
    var id = UUID()
    var rewardID: String
    var date = Date()
    var code: String
    var expires: Date

    var reward: Reward { RewardCatalog.reward(rewardID) }
    var isActive: Bool { expires > .now }
}

enum EventStatus: Hashable {
    case open, waitlist, spotsLeft(Int), inviteOnly

    var title: String {
        switch self {
        case .open: "Open"
        case .waitlist: "Waitlist"
        case .spotsLeft(let n): "\(n) spots left"
        case .inviteOnly: "Invite only"
        }
    }
    var color: Color {
        switch self {
        case .open: Volt.ok
        case .waitlist, .spotsLeft: Volt.warn
        case .inviteOnly: Volt.coral
        }
    }
}

struct ClubEvent: Identifiable, Hashable {
    let id: String
    let title: String
    let tagline: String
    let date: Date
    let durationHours: Double
    let location: String
    let cost: Double
    let requiredTier: Tier
    let status: EventStatus
    let about: String
    let icon: String
    let colors: [Color]
    let howTo: [String]

    var costText: String { cost == 0 ? "Free" : Fmt.money(cost) }
    var end: Date { date.addingTimeInterval(durationHours * 3600) }
}

struct EventRegistration: Codable, Identifiable, Hashable {
    var id = UUID()
    var eventID: String
    var date = Date()
    var code: String
    var waitlisted: Bool
}

struct Loyalty: Codable {
    var tierCredits = 0
    var rewardCredits = 0
    var scans: [ScanRecord] = []
    var redemptions: [Redemption] = []
    var registrations: [EventRegistration] = []
    // Keep the stored keys used by existing profiles.
    var lastScratch: Date?
    var lastScratchPrize: Int?
    var notificationsOn = false
}

enum LoyaltyError: LocalizedError {
    case notEnoughCredits, tierTooLow(Tier), inviteOnly, alreadyRegistered, badAmount, weeklyBonusClaimed
    var errorDescription: String? {
        switch self {
        case .notEnoughCredits: "Not enough Reward Credits for this reward yet."
        case .tierTooLow(let t): "This event is for \(t.title) members and above."
        case .inviteOnly: "This event is invite only. Your host will reach out if a seat opens."
        case .alreadyRegistered: "You're already registered for this event."
        case .badAmount: "Please enter an amount between $1 and $50,000."
        case .weeklyBonusClaimed: "You've already claimed this week's bonus."
        }
    }
}

extension Tier: Comparable {
    static func < (a: Tier, b: Tier) -> Bool { a.rawValue < b.rawValue }
}
