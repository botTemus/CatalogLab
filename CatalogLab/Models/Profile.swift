import Foundation

struct Profile: Codable, Equatable {
    static let nameLimit = 20
    static let emojis = ["🐱", "🐶", "🦊", "🐼", "🐻", "🐸", "🐨", "🐯"]

    var firstName = ""
    var lastName = ""
    var phoneNumber = ""
    var notes = ""
    var avatarEmoji = Profile.emojis.randomElement() ?? "🙂"

    static func limitedName(_ value: String) -> String {
        String(value.prefix(nameLimit))
    }
}
