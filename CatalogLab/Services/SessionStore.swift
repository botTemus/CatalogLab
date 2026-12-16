import Foundation

final class SessionStore {
    enum SignInError: LocalizedError {
        case emptyCredentials
        case invalidCredentials

        var errorDescription: String? {
            switch self {
            case .emptyCredentials: return "Введите логин и пароль."
            case .invalidCredentials: return "Неверный логин или пароль."
            }
        }
    }

    private let accounts: AccountStoring
    let profiles: ProfileStoring
    private let defaults: UserDefaults
    private let sortKey = "catalog.sortDescending"

    private(set) var isSignedIn = false

    init(accounts: AccountStoring = AccountStore(),
         profiles: ProfileStoring = ProfileStore(),
         defaults: UserDefaults = .standard) {
        self.accounts = accounts
        self.profiles = profiles
        self.defaults = defaults
    }

    func hasAccount() throws -> Bool {
        try accounts.read() != nil
    }

    var ascending: Bool {
        get { !defaults.bool(forKey: sortKey) }
        set { defaults.set(!newValue, forKey: sortKey) }
    }

    func signIn(username: String, password: String) throws {
        let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw SignInError.emptyCredentials
        }

        let entered = Credentials(username: name, password: password)
        if let saved = try accounts.read() {
            guard entered == saved else { throw SignInError.invalidCredentials }
            // A registration created in Lab 1 has no profile yet.
            if try profiles.read() == nil {
                try profiles.save(Profile())
            }
        } else {
            try profiles.removeAll()
            try profiles.save(Profile())
            try accounts.save(entered)
            defaults.removeObject(forKey: sortKey)
        }

        isSignedIn = true
    }

    func signOut() {
        isSignedIn = false
    }

    func resetRegistration() throws {
        try profiles.removeAll()
        try accounts.remove()
        defaults.removeObject(forKey: sortKey)
        signOut()
    }
}
