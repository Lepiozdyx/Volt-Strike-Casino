import SwiftUI

struct UserAccount: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var email: String
    var phone: String
    var birthDate: Date
    var passwordHash: String
    var memberNumber: String
    var createdAt = Date()
    var visits: [Visit] = []
    var isReviewProfile: Bool? = nil

    var tier: Tier { Tier.forVisits(visits.count) }
    var firstName: String { name.split(separator: " ").first.map(String.init) ?? name }
    var initials: String {
        name.split(separator: " ").prefix(2).compactMap { $0.first.map(String.init) }.joined().uppercased()
    }
    var qrPayload: String { "VOLTCLUB|MEMBER|\(memberNumber.replacingOccurrences(of: " ", with: ""))|\(id.uuidString.prefix(8))" }
}

struct Visit: Codable, Identifiable, Hashable {
    var id = UUID()
    var date: Date
}

struct GameSession: Codable, Identifiable, Hashable {
    var id = UUID()
    var userID: UUID
    var date: Date
    var slotID: String
    var durationMinutes: Int
    var budget: Double
    var cashOut: Double
    var note: String = ""

    var net: Double { cashOut - budget }
    var slot: Slot { SlotCatalog.slot(slotID) }
}

struct SlotPrefs: Codable, Hashable {
    var favorite = false
    var played = false
    var rating = 0
    var note = ""
}

enum Tier: Int, CaseIterable, Identifiable {
    case spark, current, charge, surge, thunder, storm

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .spark: "Spark"
        case .current: "Current"
        case .charge: "Charge"
        case .surge: "Surge"
        case .thunder: "Thunder"
        case .storm: "Storm"
        }
    }

    var subtitle: String {
        switch self {
        case .spark: "Welcome to the club"
        case .current: "A familiar face on the floor"
        case .charge: "Regular of the house"
        case .surge: "One of our best guests"
        case .thunder: "Distinguished member"
        case .storm: "Legend of the club"
        }
    }

    var symbol: String {
        switch self {
        case .spark: "sparkle"
        case .current: "bolt.fill"
        case .charge: "bolt.circle.fill"
        case .surge: "bolt.shield.fill"
        case .thunder: "cloud.bolt.fill"
        case .storm: "crown.fill"
        }
    }

    var threshold: Int {
        switch self {
        case .spark: 0
        case .current: 3
        case .charge: 10
        case .surge: 25
        case .thunder: 50
        case .storm: 100
        }
    }

    var colors: [Color] {
        switch self {
        case .spark: [Color(hex: 0x62E3FF), Color(hex: 0x2F8CFF)]
        case .current: [Color(hex: 0x8FB8FF), Color(hex: 0x3D5BD9)]
        case .charge: [Color(hex: 0xE6ECF5), Color(hex: 0x8D9AB3)]
        case .surge: [Color(hex: 0xFFE9A3), Color(hex: 0xD98A0B)]
        case .thunder: [Color(hex: 0xC9B6FF), Color(hex: 0x6B3DF0)]
        case .storm: [Color(hex: 0xFFE9A3), Color(hex: 0xFF4D5E)]
        }
    }

    var next: Tier? { Tier(rawValue: rawValue + 1) }

    static func forVisits(_ n: Int) -> Tier { allCases.last { n >= $0.threshold } ?? .spark }

    func progress(visits: Int) -> Double {
        guard let next else { return 1 }
        return min(1, Double(visits - threshold) / Double(next.threshold - threshold))
    }
}

struct Stats {
    let count: Int
    let minutes: Int
    let spent: Double
    let returned: Double
    let wins: Int
    let best: GameSession?

    var net: Double { returned - spent }
    var winRate: Double { count == 0 ? 0 : Double(wins) / Double(count) }
    var avgMinutes: Int { count == 0 ? 0 : minutes / count }

    init(_ sessions: [GameSession]) {
        count = sessions.count
        minutes = sessions.reduce(0) { $0 + $1.durationMinutes }
        spent = sessions.reduce(0) { $0 + $1.budget }
        returned = sessions.reduce(0) { $0 + $1.cashOut }
        wins = sessions.filter { $0.net > 0 }.count
        best = sessions.max { $0.net < $1.net }
    }
}
