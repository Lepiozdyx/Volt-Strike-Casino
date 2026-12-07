import SwiftUI

enum Volatility: String {
    case low, medium, high
    var title: String {
        switch self {
        case .low: "Low"
        case .medium: "Medium"
        case .high: "High"
        }
    }
    var level: Int {
        switch self {
        case .low: 1
        case .medium: 2
        case .high: 3
        }
    }
}

struct Slot: Identifiable, Hashable {
    let id: String
    let name: String
    let studio: String
    let tagline: String
    /// Floor-guide text: how the machine plays, in plain words.
    let howItPlays: String
    let zone: String
    let hero: String
    let symbols: [String]
    let palette: [UInt32]
    let reels: Int
    let rows: Int
    let rtp: Double
    let volatility: Volatility
    let maxWin: Int
    let minBet: Double
    let features: [String]
    let grandJackpot: Int
    let isNew: Bool
    let featured: Bool

    var colors: [Color] { palette.map { Color(hex: $0) } }
    var majorJackpot: Int { grandJackpot / 20 }
    var minorJackpot: Int { grandJackpot / 400 }
    var miniJackpot: Int { grandJackpot / 4000 }

    /// Optional illustration from the asset catalog, named "slot-<id>".
    var artwork: UIImage? { UIImage(named: "slot-\(id)") }
}

enum SlotCatalog {
    static func slot(_ id: String) -> Slot { all.first { $0.id == id } ?? all[0] }

    static let all: [Slot] = [
        Slot(id: "volt-rush", name: "Volt Rush", studio: "Bluecell Studios",
             tagline: "Charged coins lock in place and pile up power.",
             howItPlays: "Land six or more charged coins to start the respin round. Every new coin resets the counter to three spins. Fill all fifteen spots for the top prize.",
             zone: "Zone A · Bank 3", hero: "⚡", symbols: ["⚡", "🪙", "💎", "7️⃣", "🔔", "🍒", "BAR", "⭐️"],
             palette: [0x2F8CFF, 0x0E2260], reels: 5, rows: 3, rtp: 96.2, volatility: .high, maxWin: 5000, minBet: 0.4,
             features: ["Hold & Respin", "4 jackpots", "Coin multipliers"], grandJackpot: 1_250_400, isNew: false, featured: true),
        Slot(id: "thunder-coins", name: "Thunder Coins", studio: "Stormline Gaming",
             tagline: "Golden coins rain down with every thunder clap.",
             howItPlays: "Coin symbols carry cash values. A thunder symbol collects every coin on the reels at once. Three bonus symbols open twelve free spins.",
             zone: "Zone A · Bank 1", hero: "🪙", symbols: ["🪙", "⚡", "💰", "7️⃣", "🔔", "🍋", "🍉", "BAR"],
             palette: [0xFFC83D, 0x5A3A00], reels: 5, rows: 3, rtp: 96.0, volatility: .medium, maxWin: 3000, minBet: 0.2,
             features: ["Cash Collect", "Free spins", "Coin values up to x500"], grandJackpot: 845_000, isNew: true, featured: true),
        Slot(id: "neon-sevens", name: "Neon Sevens", studio: "Bluecell Studios",
             tagline: "A classic three-reel feel with a neon glow.",
             howItPlays: "Simple and fast: match sevens and bars on five fixed lines. A neon wild doubles any win it is part of. Good for short sessions.",
             zone: "Zone B · Bank 2", hero: "7️⃣", symbols: ["7️⃣", "BAR", "🍒", "🍋", "⭐️", "🔔", "💎", "🍇"],
             palette: [0xFF4FA0, 0x2A0A55], reels: 3, rows: 3, rtp: 96.5, volatility: .low, maxWin: 1000, minBet: 0.1,
             features: ["Classic reels", "Wild x2", "5 fixed lines"], grandJackpot: 50_000, isNew: false, featured: false),
        Slot(id: "storm-crown", name: "Storm Crown", studio: "Stormline Gaming",
             tagline: "The crown of the storm grows with every win.",
             howItPlays: "Each win in the free spins round adds a jewel to the crown meter. Every full meter raises the multiplier by one, up to x10.",
             zone: "Zone C · Bank 1", hero: "👑", symbols: ["👑", "💎", "⚡", "🔔", "7️⃣", "🍒", "⭐️", "BAR"],
             palette: [0x6B3DF0, 0x120A3D], reels: 5, rows: 4, rtp: 96.3, volatility: .high, maxWin: 8000, minBet: 0.5,
             features: ["Progressive multiplier", "Free spins", "Expanding wilds"], grandJackpot: 1_532_000, isNew: false, featured: true),
        Slot(id: "electric-diamonds", name: "Electric Diamonds", studio: "Prism Works",
             tagline: "Glittering gems that connect with arcs of light.",
             howItPlays: "Diamonds of the same color link up with electric arcs and pay as clusters. Linked clusters disappear and new gems drop in.",
             zone: "Zone B · Bank 4", hero: "💎", symbols: ["💎", "🔷", "🔶", "⚡", "⭐️", "🍇", "🍒", "7️⃣"],
             palette: [0x62E3FF, 0x0B3B6E], reels: 6, rows: 5, rtp: 96.1, volatility: .medium, maxWin: 4000, minBet: 0.2,
             features: ["Cluster pays", "Cascades", "Arc multipliers"], grandJackpot: 612_000, isNew: true, featured: false),
        Slot(id: "lightning-cherries", name: "Lightning Cherries", studio: "Prism Works",
             tagline: "Juicy fruit classics with a high-voltage twist.",
             howItPlays: "Fruit symbols pay left to right on ten lines. A lightning strike can turn a full reel into cherries for a guaranteed win.",
             zone: "Zone B · Bank 1", hero: "🍒", symbols: ["🍒", "🍋", "🍉", "🍇", "⚡", "7️⃣", "BAR", "🔔"],
             palette: [0xFF4D5E, 0x3D0A1A], reels: 5, rows: 3, rtp: 96.4, volatility: .low, maxWin: 1500, minBet: 0.1,
             features: ["Lightning reels", "10 lines"], grandJackpot: 23_400, isNew: false, featured: false),
        Slot(id: "power-bells", name: "Power Bells", studio: "Bluecell Studios",
             tagline: "Ring three golden bells to charge the bonus.",
             howItPlays: "Golden bells stay on the reels between spins. Collect three in one session on the same machine to start the power bonus wheel.",
             zone: "Zone A · Bank 2", hero: "🔔", symbols: ["🔔", "⚡", "7️⃣", "🍒", "🍋", "BAR", "⭐️", "💰"],
             palette: [0xFFC83D, 0x0E2260], reels: 5, rows: 3, rtp: 96.0, volatility: .medium, maxWin: 2500, minBet: 0.2,
             features: ["Sticky bells", "Bonus wheel"], grandJackpot: 401_800, isNew: false, featured: false),
        Slot(id: "plasma-fruits", name: "Plasma Fruits", studio: "Prism Works",
             tagline: "Fruit that glows like plasma under the lights.",
             howItPlays: "Pays anywhere on the screen: eight or more matching fruits win. Plasma bombs add random multipliers during free spins.",
             zone: "Zone C · Bank 3", hero: "🍋", symbols: ["🍋", "🍉", "🍇", "🍒", "🍏", "⚡", "💎", "⭐️"],
             palette: [0x3BE28A, 0x0A2E2A], reels: 6, rows: 5, rtp: 96.5, volatility: .high, maxWin: 10000, minBet: 0.2,
             features: ["Scatter pays", "Multiplier bombs", "Free spins"], grandJackpot: 988_100, isNew: true, featured: false),
        Slot(id: "cyclone-wilds", name: "Cyclone Wilds", studio: "Stormline Gaming",
             tagline: "A spinning cyclone drags wilds across the reels.",
             howItPlays: "The cyclone wild moves one reel to the left after each spin and stays until it leaves the screen, giving several connected wins.",
             zone: "Zone C · Bank 2", hero: "🌪️", symbols: ["🌪️", "⚡", "💎", "🔔", "7️⃣", "🍒", "BAR", "⭐️"],
             palette: [0x8FB8FF, 0x10123D], reels: 5, rows: 3, rtp: 95.9, volatility: .high, maxWin: 6000, minBet: 0.4,
             features: ["Walking wilds", "Respins"], grandJackpot: 312_400, isNew: false, featured: false),
        Slot(id: "golden-dynamo", name: "Golden Dynamo", studio: "Bluecell Studios",
             tagline: "The flagship machine of the floor.",
             howItPlays: "A three-level bonus: charge the dynamo with coin symbols, then choose between free spins with multipliers or a coin respin round with four jackpots.",
             zone: "Zone A · Center", hero: "🏆", symbols: ["🏆", "⚡", "🪙", "💎", "7️⃣", "👑", "🔔", "BAR"],
             palette: [0xFFC83D, 0x2F8CFF], reels: 5, rows: 4, rtp: 96.5, volatility: .high, maxWin: 12000, minBet: 1.0,
             features: ["Pick your bonus", "4 jackpots", "Multipliers up to x100"], grandJackpot: 2_004_500, isNew: false, featured: true),
    ]
}
