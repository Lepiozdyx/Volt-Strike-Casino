import SwiftUI

enum EventCatalog {
    /// Dates are relative to today so the calendar is always populated.
    static let all: [ClubEvent] = {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        func at(_ days: Int, _ hour: Int) -> Date {
            cal.date(byAdding: .hour, value: hour, to: cal.date(byAdding: .day, value: days, to: today) ?? today) ?? today
        }
        let enter = ["Arrive at the venue 20 minutes before the start.",
                     "Show this QR code to the host at the entrance.",
                     "Keep your member card with you for the evening."]
        return [
            ClubEvent(id: "slot-tournament", title: "Thunder Slot Tournament", tagline: "Three rounds, one leaderboard",
                      date: at(2, 19), durationHours: 3, location: "Main Floor · Bank C", cost: 25, requiredTier: .spark,
                      status: .spotsLeft(8),
                      about: "Fifteen-minute rounds on dedicated tournament machines. The top ten scores share a prize pool of Free Play. Entry includes one re-buy.",
                      icon: "trophy.fill", colors: [Volt.gold, Volt.goldDeep], howTo: enter),
            ClubEvent(id: "jazz-night", title: "Late Jazz at the Static Bar", tagline: "Live quartet, no cover",
                      date: at(4, 21), durationHours: 3, location: "Static Bar", cost: 0, requiredTier: .spark,
                      status: .open,
                      about: "A relaxed evening with a live jazz quartet. Members get a reserved lounge area and a welcome drink.",
                      icon: "music.note", colors: [Volt.electric, Volt.deep], howTo: enter),
            ClubEvent(id: "blackjack-class", title: "Blackjack Basics Class", tagline: "Learn the table with a dealer",
                      date: at(6, 17), durationHours: 1.5, location: "Table Games Salon", cost: 0, requiredTier: .spark,
                      status: .open,
                      about: "A friendly, no-stakes session covering rules, table etiquette and basic strategy. Practice chips only.",
                      icon: "suit.spade.fill", colors: [Volt.ok, Color(hex: 0x0E5A3A)], howTo: enter),
            ClubEvent(id: "wine-dinner", title: "Winemaker's Dinner", tagline: "Five courses, five pairings",
                      date: at(9, 19), durationHours: 3, location: "The Copper Coil", cost: 85, requiredTier: .current,
                      status: .spotsLeft(4),
                      about: "An intimate dinner with a guest winemaker. Each course comes with a paired glass and a short story behind it.",
                      icon: "wineglass.fill", colors: [Volt.coral, Color(hex: 0x5A1424)], howTo: enter),
            ClubEvent(id: "arena-show", title: "Electric Nights Live", tagline: "Club-only preview show",
                      date: at(12, 20), durationHours: 2.5, location: "Volt Arena", cost: 45, requiredTier: .current,
                      status: .waitlist,
                      about: "A members' preview of the new resident show — lights, live band and dancers. Seats are allocated by tier.",
                      icon: "sparkles", colors: [Volt.cyan, Volt.electric], howTo: enter),
            ClubEvent(id: "poker-freeroll", title: "Members Poker Freeroll", tagline: "No buy-in, real prizes",
                      date: at(15, 18), durationHours: 4, location: "Poker Room", cost: 0, requiredTier: .charge,
                      status: .spotsLeft(12),
                      about: "A Texas Hold'em freeroll for Charge members and above. Top finishers win Free Play and dining credit.",
                      icon: "suit.diamond.fill", colors: [Volt.warn, Volt.goldDeep], howTo: enter),
            ClubEvent(id: "comedy", title: "Comedy at the Lounge", tagline: "Stand-up double bill",
                      date: at(19, 21), durationHours: 2, location: "Lightning Lounge", cost: 30, requiredTier: .spark,
                      status: .open,
                      about: "Two touring stand-up comedians, one evening. Reserved member seating near the stage.",
                      icon: "theatermasks.fill", colors: [Color(hex: 0xC9B6FF), Color(hex: 0x6B3DF0)], howTo: enter),
            ClubEvent(id: "surge-reception", title: "Surge Members Reception", tagline: "Champagne and canapés",
                      date: at(23, 19), durationHours: 2, location: "Skyline Terrace", cost: 0, requiredTier: .surge,
                      status: .inviteOnly,
                      about: "A private reception on the terrace for Surge members and above, hosted by the club team.",
                      icon: "crown.fill", colors: [Volt.goldLight, Volt.gold], howTo: enter),
            ClubEvent(id: "chef-table", title: "Chef's Table", tagline: "Eight seats at the pass",
                      date: at(27, 19), durationHours: 3, location: "The Copper Coil Kitchen", cost: 120, requiredTier: .charge,
                      status: .spotsLeft(2),
                      about: "A seasonal tasting menu served at the kitchen pass, with the head chef walking you through each plate.",
                      icon: "flame.fill", colors: [Volt.coral, Volt.warn], howTo: enter),
            ClubEvent(id: "storm-gala", title: "Storm Season Gala", tagline: "The club's year-end evening",
                      date: at(34, 20), durationHours: 4, location: "Grand Ballroom", cost: 0, requiredTier: .thunder,
                      status: .inviteOnly,
                      about: "Black-tie gala for Thunder and Storm members: dinner, live music and the year's member awards.",
                      icon: "star.circle.fill", colors: [Volt.gold, Volt.coral], howTo: enter),
        ]
    }()

    static func event(_ id: String) -> ClubEvent? { all.first { $0.id == id } }
}

// MARK: - Venue (fictional placeholder — replace with the real venue)
