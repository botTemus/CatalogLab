import Foundation
import Testing
@testable import CatalogLab

// A fake replaces persistent storage with independent in-memory values.
final class MemoryAccountStore: AccountStoring {
    private(set) var credentials: Credentials?
    func read() throws -> Credentials? { credentials }
    func save(_ credentials: Credentials) throws { self.credentials = credentials }
    func remove() throws { credentials = nil }
}

final class MemoryProfileStore: ProfileStoring {
    private(set) var profile: Profile?
    private(set) var avatar: Data?

    func read() throws -> Profile? { profile }
    func save(_ profile: Profile) throws { self.profile = profile }
    func readAvatar() throws -> Data? { avatar }
    func saveAvatar(_ data: Data) throws { avatar = data }
    func removeAvatar() throws { avatar = nil }
    func removeAll() throws {
        profile = nil
        avatar = nil
    }
}

struct SessionStoreTests {
    @Test func validRegistrationCreatesProfileAndCanBeUsedToSignInAgain() throws {
        let accounts = MemoryAccountStore()
        let profiles = MemoryProfileStore()
        let suite = "CatalogLabTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let session = SessionStore(accounts: accounts, profiles: profiles, defaults: defaults)

        #expect(try !session.hasAccount())
        try session.signIn(username: "demo", password: "1234")
        #expect(session.isSignedIn)
        #expect(try session.hasAccount())
        let initialProfile = try #require(profiles.profile)

        session.signOut()
        #expect(!session.isSignedIn)
        #expect(try session.hasAccount())
        try session.signIn(username: "demo", password: "1234")
        #expect(session.isSignedIn)
        #expect(profiles.profile == initialProfile)
    }

    @Test func rejectsWrongPasswordAndEmptyCredentials() throws {
        let suite = "CatalogLabTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let session = SessionStore(
            accounts: MemoryAccountStore(), profiles: MemoryProfileStore(), defaults: defaults
        )

        #expect(throws: SessionStore.SignInError.self) {
            try session.signIn(username: " ", password: "1234")
        }
        #expect(throws: SessionStore.SignInError.self) {
            try session.signIn(username: "demo", password: "")
        }
        #expect(!session.isSignedIn)

        try session.signIn(username: "demo", password: "1234")
        session.signOut()
        #expect(throws: SessionStore.SignInError.self) {
            try session.signIn(username: "demo", password: "wrong")
        }
        #expect(!session.isSignedIn)
    }

    @Test func signOutPreservesAllDataButResetRemovesIt() throws {
        let accounts = MemoryAccountStore()
        let profiles = MemoryProfileStore()
        let suite = "CatalogLabTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let session = SessionStore(accounts: accounts, profiles: profiles, defaults: defaults)

        try session.signIn(username: "demo", password: "1234")
        var profile = try #require(profiles.profile)
        profile.notes = "Сохранённая заметка"
        try profiles.save(profile)
        let image = Data([10, 20])
        try profiles.saveAvatar(image)
        session.ascending = false

        session.signOut()
        #expect(!session.isSignedIn)
        #expect(accounts.credentials != nil)
        #expect(profiles.profile == profile)
        #expect(profiles.avatar == image)
        #expect(!session.ascending)

        try session.signIn(username: "demo", password: "1234")
        #expect(!session.ascending)
        try session.resetRegistration()
        #expect(!session.isSignedIn)
        #expect(try !session.hasAccount())
        #expect(profiles.profile == nil)
        #expect(profiles.avatar == nil)
        #expect(session.ascending)

        try session.signIn(username: "new", password: "5678")
        #expect(profiles.profile?.notes == "")
        #expect(profiles.avatar == nil)
        #expect(accounts.credentials?.username == "new")
    }

    @Test func existingLab1AccountReceivesProfileWithoutLosingSorting() throws {
        let accounts = MemoryAccountStore()
        let profiles = MemoryProfileStore()
        let suite = "CatalogLabTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        try accounts.save(Credentials(username: "old", password: "1234"))
        let session = SessionStore(accounts: accounts, profiles: profiles, defaults: defaults)
        session.ascending = false

        try session.signIn(username: "old", password: "1234")
        #expect(profiles.profile != nil)
        #expect(session.isSignedIn)
        #expect(!session.ascending)
    }
}
