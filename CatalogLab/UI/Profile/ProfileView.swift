import Foundation
import SwiftUI
import PhotosUI
import UIKit

@MainActor
struct ProfileView: View {
    private enum InputField: Hashable {
        case firstName, lastName, phoneNumber, notes
    }

    @ObservedObject var model: ProfileViewModel
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var firstName: String
    @State private var lastName: String
    @FocusState private var focusedField: InputField?

    private let blue = Color(uiColor: CatalogLayout.blue)

    init(model: ProfileViewModel) {
        self.model = model
        _firstName = State(initialValue: model.firstName)
        _lastName = State(initialValue: model.lastName)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    VStack(spacing: 10) {
                        Group {
                            if let image = model.avatar {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                ZStack {
                                    Color.blue.opacity(0.06)
                                    Text(model.profile.avatarEmoji)
                                        .font(.system(size: 58))
                                }
                            }
                        }
                        .frame(width: 132, height: 132)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .overlay {
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(blue, lineWidth: 1.5)
                        }

                        Text("Выбрать фото")
                            .font(.subheadline.weight(.medium))
                    }
                }
                .buttonStyle(.plain)
                .foregroundStyle(blue)
                .accessibilityLabel("Выбрать фотографию профиля")

                if model.avatar != nil {
                    Button("Удалить фото", role: .destructive) {
                        selectedPhoto = nil
                        model.removePhoto()
                    }
                    .font(.subheadline)
                }

                field("Имя", text: $firstName, focus: .firstName, contentType: .givenName, capitalization: .words)
                    .onChange(of: firstName) { value in
                        let limited = Profile.limitedName(value)
                        if model.firstName != limited {
                            model.firstName = limited
                        }
                        // Reset the actual text even when the saved name has not changed.
                        if value != model.firstName {
                            firstName = model.firstName
                        }
                    }

                field("Фамилия", text: $lastName, focus: .lastName, contentType: .familyName, capitalization: .words)
                    .onChange(of: lastName) { value in
                        let limited = Profile.limitedName(value)
                        if model.lastName != limited {
                            model.lastName = limited
                        }
                        if value != model.lastName {
                            lastName = model.lastName
                        }
                    }

                VStack(alignment: .leading, spacing: 6) {
                    let invalid = !model.phoneNumber.isEmpty && !model.isPhoneValid
                    field("Номер телефона", text: $model.phoneNumber, focus: .phoneNumber, invalid: invalid,
                          keyboard: .phonePad, contentType: .telephoneNumber, capitalization: .never)

                    if invalid {
                        Text("Введите российский номер телефона (+7 или 8).")
                            .font(.caption)
                            .foregroundStyle(.red)
                            .accessibilityLabel("Номер телефона не прошёл валидацию")
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Заметки")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(blue)
                    TextEditor(text: $model.notes)
                        .focused($focusedField, equals: .notes)
                        .frame(minHeight: 160)
                        .padding(8)
                        .overlay {
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(blue, lineWidth: 1.5)
                        }
                        .accessibilityLabel("Заметки")
                }
            }
            .padding(.horizontal, 30)
            .padding(.vertical, 24)
            .frame(maxWidth: 500)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.white)
        .task(id: selectedPhoto) {
            guard let item = selectedPhoto else { return }

            do {
                guard let data = try await item.loadTransferable(type: Data.self) else {
                    if !Task.isCancelled {
                        model.errorMessage = "Не удалось загрузить фотографию."
                    }
                    return
                }
                guard !Task.isCancelled else { return }
                model.setPhoto(from: data)
            } catch {
                guard !Task.isCancelled else { return }
                model.errorMessage = "Не удалось загрузить фотографию: \(error.localizedDescription)"
            }
        }
        .alert("Ошибка", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    private func field(
        _ title: String, text: Binding<String>, focus: InputField, invalid: Bool = false,
        keyboard: UIKeyboardType = .default, contentType: UITextContentType? = nil,
        capitalization: TextInputAutocapitalization = .sentences
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(invalid ? Color.red : blue)
            TextField(title, text: text)
                .focused($focusedField, equals: focus)
                .keyboardType(keyboard)
                .textContentType(contentType)
                .textInputAutocapitalization(capitalization)
                .padding(12)
                .foregroundStyle(invalid ? Color.red : Color.primary)
                .overlay {
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(invalid ? Color.red : blue, lineWidth: 1.5)
                }

            if focusedField == focus,
               (focus == .firstName || focus == .lastName),
               text.wrappedValue.count >= Profile.nameLimit {
                Text("Максимум \(Profile.nameLimit) символов")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
