import Foundation
import UIKit

final class CatalogViewController: UIViewController, UITextFieldDelegate {
    private enum Screen {
        case auth, loading, error, catalog
    }

    private var screen = Screen.auth
    private var hasAccount = false
    private var catalog: Catalog?
    private var loadTask: Task<Void, Never>?
    private var ascending = true
    private let sortKey = "catalog.sortDescending"

    private let login = UITextField()
    private let password = UITextField()
    private let submit = UIButton(type: .system)
    private let formError = UILabel()

    private let exit = UIButton(type: .system)
    private let status = UILabel()
    private let retry = UIButton(type: .system)

    private let page = UIScrollView()
    private let orangeRow = UIScrollView()
    private let search = UITextField()
    private let sort = UIButton(type: .system)
    private let emptyPhones = UILabel()
    private let emptyAccessories = UILabel()
    private var phoneCards: [ProductCard] = []
    private var accessoryCards: [ProductCard] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        configureControls()
        do {
            hasAccount = try AccountStore.read() != nil
            showAuth()
        } catch {
            showAuth()
            formError.text = "Не удалось прочитать данные учётной записи."
        }
    }

    private func configureControls() {
        configureField(login, placeholder: "Логин", radius: 14)
        login.returnKeyType = .next
        configureField(password, placeholder: "Пароль", radius: 14)
        password.isSecureTextEntry = true
        password.returnKeyType = .go
        configureButton(submit, title: "Войти", action: #selector(signIn))
        configureLabel(formError, color: .systemRed, size: 15)

        configureButton(exit, title: "", action: #selector(logout))
        exit.setImage(UIImage(systemName: "rectangle.portrait.and.arrow.right"), for: .normal)
        exit.tintColor = CatalogLayout.blue
        CatalogLayout.outline(exit, radius: 9)
        exit.accessibilityLabel = "Выйти"
        configureLabel(status, color: CatalogLayout.blue, size: 22)
        status.accessibilityTraits.insert(.updatesFrequently)
        configureButton(retry, title: "Загрузить ещё раз", action: #selector(loadCatalog))
        configureField(search, placeholder: "🔎 Поиск", radius: 11)
        search.returnKeyType = .search
        search.clearButtonMode = .whileEditing
        search.accessibilityLabel = "Поиск по смартфонам"
        search.addTarget(self, action: #selector(searchChanged), for: .editingChanged)
        configureButton(sort, title: "", action: #selector(toggleSort))
        sort.tintColor = CatalogLayout.blue
        CatalogLayout.outline(sort, radius: 8)

        page.contentInsetAdjustmentBehavior = .never
        page.keyboardDismissMode = .onDrag
        page.showsVerticalScrollIndicator = false
        orangeRow.contentInsetAdjustmentBehavior = .never
        orangeRow.showsHorizontalScrollIndicator = false
        orangeRow.directionalLockEnabled = true
        configureLabel(emptyPhones, color: CatalogLayout.orange, size: 16)
        configureLabel(emptyAccessories, color: CatalogLayout.green, size: 16)
    }

    private func configureField(_ field: UITextField, placeholder: String, radius: CGFloat) {
        field.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [.foregroundColor: CatalogLayout.blue]
        )
        field.font = .systemFont(ofSize: 21, weight: .medium)
        field.textColor = CatalogLayout.blue
        field.tintColor = CatalogLayout.blue
        field.textAlignment = .center
        field.backgroundColor = .white
        field.autocorrectionType = .no
        field.autocapitalizationType = .none
        field.delegate = self
        CatalogLayout.outline(field, radius: radius)
    }

    private func configureButton(_ button: UIButton, title: String, action: Selector) {
        button.setTitle(title, for: .normal)
        button.setTitleColor(CatalogLayout.blue, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 21, weight: .medium)
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.7
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    private func configureLabel(_ label: UILabel, color: UIColor, size: CGFloat) {
        label.textColor = color
        label.font = .systemFont(ofSize: size, weight: .medium)
        label.textAlignment = .center
        label.numberOfLines = 0
    }

    private func show(_ nextScreen: Screen, views: [UIView]) {
        view.endEditing(true)
        for current in view.subviews { current.removeFromSuperview() }
        screen = nextScreen
        for item in views { view.addSubview(item) }
        view.setNeedsLayout()
    }

    private func showAuth() {
        login.text = nil
        password.text = nil
        formError.text = nil
        submit.setTitle(hasAccount ? "Войти" : "Зарегистрироваться", for: .normal)
        show(.auth, views: [login, password, submit, formError])
    }

    @objc private func signIn() {
        let name = (login.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let secret = password.text ?? ""
        guard !name.isEmpty, !secret.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            formError.text = "Введите логин и пароль."
            return
        }

        let entered = Credentials(username: name, password: secret)
        do {
            if let saved = try AccountStore.read() {
                hasAccount = true
                submit.setTitle("Войти", for: .normal)
                guard entered == saved else {
                    formError.text = "Неверный логин или пароль."
                    return
                }
            } else {
                try AccountStore.save(entered)
                hasAccount = true
                UserDefaults.standard.removeObject(forKey: sortKey)
            }
        } catch {
            formError.text = "Не удалось сохранить или прочитать учётные данные."
            return
        }

        ascending = !UserDefaults.standard.bool(forKey: sortKey)
        login.text = nil
        password.text = nil
        loadCatalog()
    }

    @objc private func loadCatalog() {
        loadTask?.cancel()
        status.text = "Загрузка..."
        show(.loading, views: [exit, status])

        loadTask = Task { [weak self] in
            do {
                let loaded = try await CatalogAPI.load()
                guard !Task.isCancelled, let self = self else { return }
                self.showCatalog(loaded)
            } catch {
                guard !Task.isCancelled, let self = self else { return }
                let message = error is DecodingError
                    ? "Не удалось прочитать данные каталога."
                    : error.localizedDescription
                self.status.text = message
                self.show(.error, views: [self.exit, self.status, self.retry])
            }
        }
    }

    private func showCatalog(_ loaded: Catalog) {
        catalog = loaded
        search.text = nil
        page.addSubview(exit)
        page.addSubview(search)
        page.addSubview(sort)
        page.addSubview(orangeRow)
        page.addSubview(emptyPhones)
        page.addSubview(emptyAccessories)
        updatePhones()
        updateAccessories()
        show(.catalog, views: [page])
        page.setContentOffset(.zero, animated: false)
    }

    @objc private func logout() {
        do {
            try AccountStore.remove()
        } catch {
            let alert = UIAlertController(
                title: "Не удалось выйти",
                message: "Не удалось удалить учётную запись. Попробуйте ещё раз.",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "ОК", style: .default, handler: nil))
            present(alert, animated: true)
            return
        }

        loadTask?.cancel()
        loadTask = nil
        UserDefaults.standard.removeObject(forKey: sortKey)
        hasAccount = false
        ascending = true
        catalog = nil
        search.text = nil
        status.text = nil
        updatePhones()
        updateAccessories()
        showAuth()
    }

    @objc private func searchChanged() {
        updatePhones()
    }

    private func updatePhones() {
        for card in phoneCards { card.removeFromSuperview() }
        let products = catalog?.matchingPhones(search.text ?? "") ?? []
        phoneCards = products.map { ProductCard(product: $0, isPhone: true) }
        for card in phoneCards { orangeRow.addSubview(card) }

        emptyPhones.text = (search.text ?? "").isEmpty ? "Смартфонов нет" : "Ничего не найдено"
        emptyPhones.isHidden = !phoneCards.isEmpty
        orangeRow.setContentOffset(.zero, animated: false)
        view.setNeedsLayout()
    }

    @objc private func toggleSort() {
        ascending.toggle()
        UserDefaults.standard.set(!ascending, forKey: sortKey)
        updateAccessories()
    }

    private func updateAccessories() {
        for card in accessoryCards { card.removeFromSuperview() }
        let products = catalog?.sortedAccessories(ascending: ascending) ?? []
        accessoryCards = products.map { ProductCard(product: $0, isPhone: false) }
        for card in accessoryCards { page.addSubview(card) }

        let icon = ascending ? "arrow.up" : "arrow.down"
        sort.setImage(UIImage(systemName: icon), for: .normal)
        sort.accessibilityLabel = ascending ? "Цена по возрастанию" : "Цена по убыванию"
        sort.accessibilityHint = "Меняет направление сортировки"
        emptyAccessories.text = "Аксессуаров нет"
        emptyAccessories.isHidden = !accessoryCards.isEmpty
        view.setNeedsLayout()
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField === login {
            password.becomeFirstResponder()
        } else if textField === password {
            signIn()
        } else {
            textField.resignFirstResponder()
        }
        return true
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let area = view.safeAreaLayoutGuide.layoutFrame
        guard area.width > 0, area.height > 0 else { return }
        let scale = area.width / CatalogLayout.width

        switch screen {
        case .auth:
            let shift = area.height * CatalogLayout.login.minY / CatalogLayout.height - CatalogLayout.login.minY * scale
            login.frame = CatalogLayout.scaled(CatalogLayout.login, by: scale).offsetBy(dx: area.minX, dy: area.minY + shift)
            password.frame = CatalogLayout.scaled(CatalogLayout.password, by: scale).offsetBy(dx: area.minX, dy: area.minY + shift)
            submit.frame = CatalogLayout.scaled(CatalogLayout.submit, by: scale).offsetBy(dx: area.minX, dy: area.minY + shift)
            formError.frame = CGRect(x: login.frame.minX, y: submit.frame.maxY, width: login.frame.width, height: 64)
        case .loading, .error:
            exit.frame = CatalogLayout.scaled(CatalogLayout.loadingExit, by: scale).offsetBy(dx: area.minX, dy: area.minY)
            status.frame = CGRect(x: area.minX + 30, y: area.midY - 42, width: area.width - 60, height: 84)
            retry.frame = CGRect(x: area.minX + 30, y: status.frame.maxY, width: area.width - 60, height: 44)
        case .catalog:
            let bottomInset = view.safeAreaInsets.bottom
            page.frame = CGRect(
                x: area.minX, y: area.minY,
                width: area.width, height: area.height + bottomInset
            )
            page.contentInset.bottom = bottomInset
            layoutCatalog(scale: scale)
        }
    }

    private func layoutCatalog(scale: CGFloat) {
        exit.frame = CatalogLayout.scaled(CatalogLayout.catalogExit, by: scale)
        search.frame = CatalogLayout.scaled(CatalogLayout.search, by: scale)
        sort.frame = CatalogLayout.scaled(CatalogLayout.sort, by: scale)

        let phone = CatalogLayout.scaled(CatalogLayout.phones, by: scale)
        orangeRow.frame = CGRect(x: 0, y: phone.minY, width: page.bounds.width, height: phone.height)
        emptyPhones.frame = CGRect(x: phone.minX, y: phone.minY, width: page.bounds.width - 2 * phone.minX, height: phone.height)
        let phoneStep = phone.width + CatalogLayout.phoneSpacing * scale
        for (index, card) in phoneCards.enumerated() {
            card.frame = CGRect(x: phone.minX + CGFloat(index) * phoneStep, y: 0, width: phone.width, height: phone.height)
        }
        let rowWidth = phoneCards.last.map { $0.frame.maxX + phone.minX } ?? orangeRow.bounds.width
        orangeRow.contentSize = CGSize(width: max(rowWidth, orangeRow.bounds.width), height: phone.height)

        let accessoryFrame = CatalogLayout.scaled(CatalogLayout.accessories, by: scale)
        emptyAccessories.frame = accessoryFrame
        let accessoryStep = accessoryFrame.height + CatalogLayout.accessorySpacing * scale
        for (index, card) in accessoryCards.enumerated() {
            card.frame = accessoryFrame.offsetBy(dx: 0, dy: CGFloat(index) * accessoryStep)
        }
        let bottom = (accessoryCards.last?.frame.maxY ?? accessoryFrame.maxY) + 24 * scale
        page.contentSize = CGSize(width: page.bounds.width, height: max(bottom, page.bounds.height))
    }
}
