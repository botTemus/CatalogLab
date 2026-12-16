import Foundation
import Testing
@testable import CatalogLab

struct ProfileTests {
    @Test func namesAreLimitedToTwentyCharacters() {
        let longName = String(repeating: "А", count: 25)
        #expect(Profile.limitedName(longName).count == 20)
        #expect(Profile.limitedName("Анна") == "Анна")
        #expect(Profile.limitedName("").isEmpty)
    }

    @Test func unicodeCharactersAreCountedCorrectly() {
        let family = "👨‍👩‍👧‍👦"
        let longName = String(repeating: family, count: 21)
        #expect(Profile.limitedName(longName) == String(repeating: family, count: 20))
    }

    @Test func profileAndAvatarSurviveReloadAndAreRemovedOnReset() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let store = ProfileStore(directory: directory)
        defer { try? store.removeAll() }

        var profile = Profile()
        profile.firstName = "Анна"
        profile.lastName = "Иванова"
        profile.phoneNumber = "+79161234567"
        profile.notes = String(repeating: "Заметка ", count: 1_000)
        let photo = Data([1, 2, 3])

        try store.save(profile)
        try store.saveAvatar(photo)

        let reloaded = ProfileStore(directory: directory)
        #expect(try reloaded.read() == profile)
        #expect(try reloaded.readAvatar() == photo)
        #expect(Profile.emojis.contains(profile.avatarEmoji))

        try reloaded.removeAvatar()
        #expect(try store.readAvatar() == nil)
        #expect(try store.read() == profile)

        try store.saveAvatar(photo)
        try reloaded.removeAll()
        #expect(try store.read() == nil)
        #expect(try store.readAvatar() == nil)
    }

    @Test @MainActor func editingProfilePersistsLimitedNamesAndUnrestrictedNotes() throws {
        let store = MemoryProfileStore()
        let model = try ProfileViewModel(store: store)
        model.firstName = String(repeating: "Я", count: 30)
        model.lastName = String(repeating: "Б", count: 25)
        model.phoneNumber = "+79161234567"
        model.notes = String(repeating: "Текст", count: 500)

        #expect(model.firstName.count == 20)
        #expect(model.lastName.count == 20)
        #expect(model.isPhoneValid)
        #expect(model.notes.count == 2_500)
        #expect(store.profile == model.profile)

        model.phoneNumber = "123"
        #expect(!model.isPhoneValid)
        model.deactivate()
        model.firstName = "Не должно сохраниться"
        #expect(model.firstName.count == 20)
    }
}
