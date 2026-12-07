import Foundation

struct AccountSnapshot: Codable {
    var users: [UserAccount] = []
    var sessions: [GameSession] = []
    var prefs: [String: SlotPrefs] = [:]
    var loyaltyByUser: [UUID: Loyalty]? = [:]
}

struct AccountStorage {
    private let directory: URL

    init(directory: URL = .documentsDirectory) {
        self.directory = directory
    }

    private var file: URL { directory.appending(path: "voltclub-data.json") }
    private var legacyLoyaltyFile: URL { directory.appending(path: "voltclub-loyalty.json") }

    func load() throws -> AccountSnapshot {
        var snapshot = try read(AccountSnapshot.self, at: file) ?? AccountSnapshot(loyaltyByUser: nil)
        if snapshot.loyaltyByUser == nil {
            let legacy = try read([UUID: Loyalty].self, at: legacyLoyaltyFile)
            snapshot.loyaltyByUser = legacy ?? [:]
            if legacy != nil {
                try? removeLegacy(afterSaving: snapshot)
            }
        } else {
            // A previous launch may have exited between saving the migration and removing the source.
            try? removeLegacy()
        }
        return snapshot
    }

    func save(_ snapshot: AccountSnapshot) throws {
        try JSONEncoder().encode(snapshot).write(to: file, options: [.atomic, .completeFileProtection])
    }

    func removeLegacy(afterSaving snapshot: AccountSnapshot) throws {
        guard FileManager.default.fileExists(atPath: legacyLoyaltyFile.path) else { return }
        try save(snapshot)
        try removeLegacy()
    }

    private func removeLegacy() throws {
        do {
            try FileManager.default.removeItem(at: legacyLoyaltyFile)
        } catch let error as CocoaError where error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile {
            return
        }
    }

    private func read<T: Decodable>(_ type: T.Type, at url: URL) throws -> T? {
        do {
            return try JSONDecoder().decode(type, from: Data(contentsOf: url))
        } catch let error as CocoaError where error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile {
            return nil
        }
    }
}
