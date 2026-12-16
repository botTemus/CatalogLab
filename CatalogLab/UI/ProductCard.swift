import Foundation
import UIKit

final class ProductCard: UIView {
    private static let orangePattern = pattern(CatalogLayout.orange, opacity: 0.17)
    private static let greenPattern = pattern(CatalogLayout.green, opacity: 0.29)

    private let text = UILabel()
    private let thumbnailView = UIImageView()
    private var thumbnailTask: Task<Void, Never>?

    init(product: Product, isPhone: Bool) {
        super.init(frame: .zero)
        let color = isPhone ? CatalogLayout.orange : CatalogLayout.green
        backgroundColor = isPhone ? Self.orangePattern : Self.greenPattern
        CatalogLayout.outline(self, color: color, radius: 18)

        text.text = "\(product.title)\n\(String(format: "$%.2f", product.price))"
        text.font = .systemFont(ofSize: isPhone ? 14 : 16, weight: .medium)
        text.textColor = UIColor(white: 0.15, alpha: 1)
        text.numberOfLines = 0
        text.textAlignment = isPhone ? .center : .left
        addSubview(text)

        if isPhone, let url = product.thumbnail {
            thumbnailView.contentMode = .scaleAspectFit
            thumbnailTask = Task { [weak self] in
                guard let (data, response) = try? await URLSession.shared.data(from: url),
                      !Task.isCancelled,
                      let http = response as? HTTPURLResponse,
                      (200..<300).contains(http.statusCode),
                      let image = UIImage(data: data),
                      let self = self else { return }

                self.thumbnailView.image = image
                self.addSubview(self.thumbnailView)
                self.setNeedsLayout()
            }
        }
    }

    required init?(coder: NSCoder) {
        return nil
    }

    deinit {
        thumbnailTask?.cancel()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let area = bounds.insetBy(dx: 12, dy: 8)
        guard thumbnailView.superview != nil else {
            text.frame = area
            return
        }

        let imageHeight = area.height * 0.42
        thumbnailView.frame = CGRect(
            x: area.minX, y: area.minY,
            width: area.width, height: imageHeight
        )
        text.frame = CGRect(
            x: area.minX, y: thumbnailView.frame.maxY + 4,
            width: area.width, height: area.height - imageHeight - 4
        )
    }

    private static func pattern(_ color: UIColor, opacity: CGFloat) -> UIColor {
        let size = CGSize(width: 6, height: 6)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            let drawing = context.cgContext
            drawing.setFillColor(UIColor.white.cgColor)
            drawing.fill(CGRect(origin: .zero, size: size))
            drawing.setStrokeColor(color.withAlphaComponent(opacity).cgColor)
            drawing.setLineWidth(0.7)
            drawing.move(to: CGPoint(x: 0, y: 6))
            drawing.addLine(to: CGPoint(x: 6, y: 0))
            drawing.strokePath()
        }
        return UIColor(patternImage: image)
    }
}
