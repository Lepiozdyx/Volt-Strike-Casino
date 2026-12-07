import Foundation

extension AppStore {
    var loyalty: Loyalty {
        guard let currentUserID else { return Loyalty() }
        return loyaltyByUser[currentUserID] ?? Loyalty()
    }

    private func mutateLoyalty(_ change: (inout Loyalty) -> Void) throws {
        guard let currentUserID else { throw AuthError.noActiveAccount }
        var updated = loyalty
        change(&updated)
        try commit { $0.loyaltyByUser?[currentUserID] = updated }
    }

    static func makeCode(_ prefix: String) -> String {
        let chars = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        let part = { String((0..<4).map { _ in chars.randomElement()! }) }
        return "\(prefix)-\(part())-\(part())"
    }

    // Scanner
    @discardableResult
    func recordScan(mode: ScanMode, amount: Double, detail: String) throws -> ScanRecord {
        guard amount >= 1, amount <= 50_000 else { throw LoyaltyError.badAmount }
        let c = mode.credits(for: amount)
        let rec = ScanRecord(mode: mode, detail: detail, amount: amount, tierCredits: c.tier, rewardCredits: c.reward)
        try mutateLoyalty {
            $0.tierCredits += c.tier
            $0.rewardCredits += c.reward
            $0.scans.insert(rec, at: 0)
        }
        return rec
    }

    /// Parses a QR payload. Expected formats (from the venue's systems):
    /// `VOLTCLUB|SLOT|<machine>|<coin-in>` and `VOLTCLUB|RECEIPT|<outlet>|<total>`.
    /// Anything else is rejected.
    static func parseScan(_ payload: String, mode: ScanMode) -> (detail: String, amount: Double)? {
        let p = payload.split(separator: "|").map(String.init)
        guard p.count == 4, p[0] == "VOLTCLUB", let amount = Double(p[3]) else { return nil }
        switch (mode, p[1]) {
        case (.slots, "SLOT"): return ("Machine \(p[2])", amount)
        case (.dining, "RECEIPT"): return (p[2].replacingOccurrences(of: "_", with: " "), amount)
        default: return nil
        }
    }

    // Weekly bonus
    var weeklyBonusAvailable: Bool {
        guard let last = loyalty.lastScratch else { return true }
        return !Calendar.current.isDate(last, equalTo: .now, toGranularity: .weekOfYear)
    }

    var nextWeeklyBonusDate: Date {
        let cal = Calendar.current
        let start = cal.dateInterval(of: .weekOfYear, for: .now)?.end ?? .now
        return cal.startOfDay(for: start)
    }

    func claimWeeklyBonus() throws {
        guard weeklyBonusAvailable else { throw LoyaltyError.weeklyBonusClaimed }
        let prize = [25, 25, 50, 50, 50, 75, 100, 100, 150, 250].randomElement()!
        try mutateLoyalty {
            $0.lastScratch = .now
            $0.lastScratchPrize = prize
            $0.rewardCredits += prize
            $0.scans.insert(ScanRecord(mode: .dining, detail: "Weekly bonus", amount: 0, tierCredits: 0, rewardCredits: prize), at: 0)
        }
    }

    // Rewards
    @discardableResult
    func redeem(_ reward: Reward) throws -> Redemption {
        guard loyalty.rewardCredits >= reward.cost else { throw LoyaltyError.notEnoughCredits }
        let r = Redemption(rewardID: reward.id, code: Self.makeCode("VCR"),
                           expires: Calendar.current.date(byAdding: .day, value: reward.validDays, to: .now) ?? .now)
        try mutateLoyalty {
            $0.rewardCredits -= reward.cost
            $0.redemptions.insert(r, at: 0)
        }
        return r
    }

    // Events
    func registration(for event: ClubEvent) -> EventRegistration? {
        loyalty.registrations.first { $0.eventID == event.id }
    }

    @discardableResult
    func register(for event: ClubEvent) throws -> EventRegistration {
        guard let user = currentUser else { throw LoyaltyError.alreadyRegistered }
        guard registration(for: event) == nil else { throw LoyaltyError.alreadyRegistered }
        guard user.tier >= event.requiredTier else {
            throw event.status == .inviteOnly ? LoyaltyError.inviteOnly : LoyaltyError.tierTooLow(event.requiredTier)
        }
        let reg = EventRegistration(eventID: event.id, code: Self.makeCode("VCE"), waitlisted: event.status == .waitlist)
        try mutateLoyalty { $0.registrations.append(reg) }
        return reg
    }

    func cancelRegistration(_ event: ClubEvent) {
        try? mutateLoyalty { $0.registrations.removeAll { $0.eventID == event.id } }
    }

    func setNotifications(_ on: Bool) { try? mutateLoyalty { $0.notificationsOn = on } }

    #if DEBUG
    func seedLoyaltyDemo() {
        try? mutateLoyalty { l in
            guard l.scans.isEmpty else { return }
            let cal = Calendar.current
            let seed: [(Int, ScanMode, String, Double)] = [
                (1, .slots, "Machine VR-214", 180), (3, .dining, "The Copper Coil", 96),
                (5, .tables, "Blackjack · Table 7", 300), (8, .slots, "Machine SC-031", 240),
                (12, .dining, "Static Bar", 42), (15, .slots, "Machine GD-118", 420),
            ]
            for (days, mode, detail, amount) in seed {
                let c = mode.credits(for: amount)
                l.scans.append(ScanRecord(date: cal.date(byAdding: .day, value: -days, to: .now) ?? .now,
                                          mode: mode, detail: detail, amount: amount, tierCredits: c.tier, rewardCredits: c.reward))
                l.tierCredits += c.tier
                l.rewardCredits += c.reward
            }
            l.tierCredits += 600
            l.rewardCredits += 900
        }
    }
    #endif
}
