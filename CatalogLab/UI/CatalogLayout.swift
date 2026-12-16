import UIKit

enum CatalogLayout {
    static let blue = UIColor(red: 25 / 255.0, green: 113 / 255.0, blue: 194 / 255.0, alpha: 1)
    static let orange = UIColor(red: 240 / 255.0, green: 140 / 255.0, blue: 0, alpha: 1)
    static let green = UIColor(red: 47 / 255.0, green: 158 / 255.0, blue: 68 / 255.0, alpha: 1)

    static let width: CGFloat = 378
    static let height: CGFloat = 615

    static let login = CGRect(x: 62, y: 141, width: 254, height: 60)
    static let password = CGRect(x: 62, y: 221, width: 254, height: 61)
    static let submit = CGRect(x: 62, y: 315, width: 254, height: 46)

    static let loadingExit = CGRect(x: 29, y: 40, width: 41, height: 41)
    static let catalogExit = CGRect(x: 29, y: 30, width: 40, height: 41)
    static let search = CGRect(x: 89, y: 30, width: 200, height: 42)
    static let sort = CGRect(x: 309, y: 32, width: 38, height: 37)

    static let phones = CGRect(x: 30, y: 101, width: 134, height: 110)
    static let accessories = CGRect(x: 30, y: 235, width: 325, height: 94)
    static let phoneSpacing: CGFloat = 9
    static let accessorySpacing: CGFloat = 14

    static func scaled(_ rect: CGRect, by scale: CGFloat) -> CGRect {
        CGRect(x: rect.minX * scale, y: rect.minY * scale, width: rect.width * scale, height: rect.height * scale)
    }

    @MainActor
    static func outline(_ view: UIView, color: UIColor = CatalogLayout.blue, radius: CGFloat) {
        view.layer.borderColor = color.cgColor
        view.layer.borderWidth = 1.5
        view.layer.cornerRadius = radius
        view.clipsToBounds = true
    }
}
