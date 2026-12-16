import Foundation

protocol ProfileStoring {
    func read() throws -> Profile?
    func save(_ profile: Profile) throws
    func readAvatar() throws -> Data?
    func saveAvatar(_ data: Data) throws
    func removeAvatar() throws
    func removeAll() throws
}

struct ProfileStore: ProfileStoring {
    let directory: URL

    init(directory: URL = FileManager.default.urls(
        for: .applicationSupportDirectory, in: .userDomainMask
    )[0].appendingPathComponent("CatalogLabProfile", isDirectory: true)) {
        self.directory = directory
    }

    private var profileURL: URL { directory.appendingPathComponent("profile.json") }
    private var avatarURL: URL { directory.appendingPathComponent("avatar.jpg") }

    func read() throws -> Profile? {
        guard let data = try readData(at: profileURL) else { return nil }
        return try JSONDecoder().decode(Profile.self, from: data)
    }

    func save(_ profile: Profile) throws {
        try write(JSONEncoder().encode(profile), to: profileURL)
    }

    func readAvatar() throws -> Data? {
        try readData(at: avatarURL)
    }

    func saveAvatar(_ data: Data) throws {
        try write(data, to: avatarURL)
    }

    func removeAvatar() throws {
        try remove(avatarURL)
    }

    func removeAll() throws {
        try remove(directory)
    }

    private func readData(at url: URL) throws -> Data? {
        do {
            return try Data(contentsOf: url)
        } catch let error as CocoaError where
            error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return nil
        }
    }

    private func write(_ data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
    }

    private func remove(_ url: URL) throws {
        do {
            try FileManager.default.removeItem(at: url)
        } catch let error as CocoaError where
            error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile {
            return
        }
    }
}
