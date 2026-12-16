import Foundation

struct Credentials: Codable, Equatable {
    let username: String
    let password: String
}

protocol AccountStoring {
    func read() throws -> Credentials?
    func save(_ credentials: Credentials) throws
    func remove() throws
}

struct AccountStore: AccountStoring {
    private func fileURL(createDirectory: Bool = false) throws -> URL {
        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: createDirectory
        )
        return directory.appendingPathComponent("account.json")
    }

    func read() throws -> Credentials? {
        do {
            let data = try Data(contentsOf: fileURL())
            return try JSONDecoder().decode(Credentials.self, from: data)
        } catch let error as CocoaError where
            error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return nil
        }
    }

    func save(_ credentials: Credentials) throws {
        let data = try JSONEncoder().encode(credentials)
        try data.write(to: fileURL(createDirectory: true), options: [.atomic, .completeFileProtection])
    }

    func remove() throws {
        do {
            try FileManager.default.removeItem(at: fileURL())
        } catch let error as CocoaError where error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile {
            return
        }
    }
}
