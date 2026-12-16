import Foundation
import SwiftUI
import UIKit

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published private(set) var profile: Profile
    @Published private(set) var avatar: UIImage?
    @Published var errorMessage: String?

    private let store: ProfileStoring
    private var isActive = true

    init(store: ProfileStoring) throws {
        self.store = store
        if let saved = try store.read() {
            profile = saved
        } else {
            let initial = Profile()
            try store.save(initial)
            profile = initial
        }

        if let data = try store.readAvatar() {
            avatar = UIImage(data: data)
        }
    }

    var isPhoneValid: Bool {
        PhoneValidator.isValid(profile.phoneNumber)
    }

    var firstName: String {
        get { profile.firstName }
        set { update(\.firstName, to: Profile.limitedName(newValue)) }
    }

    var lastName: String {
        get { profile.lastName }
        set { update(\.lastName, to: Profile.limitedName(newValue)) }
    }

    var phoneNumber: String {
        get { profile.phoneNumber }
        set { update(\.phoneNumber, to: newValue) }
    }

    var notes: String {
        get { profile.notes }
        set { update(\.notes, to: newValue) }
    }

    private func update(_ keyPath: WritableKeyPath<Profile, String>, to value: String) {
        guard isActive else { return }
        if profile[keyPath: keyPath] == value {
            // Notify a TextField when extra characters have been clipped.
            objectWillChange.send()
            return
        }
        var edited = profile
        edited[keyPath: keyPath] = value

        do {
            try store.save(edited)
            profile = edited
        } catch {
            errorMessage = "Не удалось сохранить профиль: \(error.localizedDescription)"
        }
    }

    func setPhoto(from data: Data) {
        guard isActive else { return }
        guard let image = UIImage(data: data), image.size.width > 0, image.size.height > 0 else {
            errorMessage = "Не удалось открыть фотографию."
            return
        }

        // Limit the longest side to 600 pixels before storing the image.
        let factor = min(1, 600 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * factor, height: image.size.height * factor)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { context in
            context.cgContext.setFillColor(UIColor.white.cgColor)
            context.cgContext.fill(CGRect(origin: .zero, size: size))
            image.draw(in: CGRect(origin: .zero, size: size))
        }

        guard let jpeg = resized.jpegData(compressionQuality: 0.85) else {
            errorMessage = "Не удалось обработать фотографию."
            return
        }

        do {
            try store.saveAvatar(jpeg)
            avatar = resized
        } catch {
            errorMessage = "Не удалось сохранить фотографию: \(error.localizedDescription)"
        }
    }

    func removePhoto() {
        guard isActive else { return }
        do {
            try store.removeAvatar()
            avatar = nil
        } catch {
            errorMessage = "Не удалось удалить фотографию: \(error.localizedDescription)"
        }
    }

    func deactivate() {
        // Ignore late results from a photo picker after logout/reset.
        isActive = false
    }
}
