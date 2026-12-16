import Foundation

enum CatalogAPI {
    private struct Response: Decodable {
        let products: [Product]
    }

    private enum RequestError: LocalizedError {
        case invalidResponse
        case httpStatus(Int)

        var errorDescription: String? {
            switch self {
            case .invalidResponse:
                return "Сервер вернул неверный ответ."
            case .httpStatus(let status):
                return "Сервер вернул ошибку HTTP \(status)."
            }
        }
    }

    static func load() async throws -> Catalog {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = 15
        configuration.timeoutIntervalForResource = 25
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }

        async let phones = products(
            from: URL(string: "https://dummyjson.com/products/category/smartphones")!,
            using: session
        )
        async let accessories = products(
            from: URL(string: "https://dummyjson.com/products/category/mobile-accessories")!,
            using: session
        )
        return try await Catalog(phones: phones, accessories: accessories)
    }

    private static func products(from url: URL, using session: URLSession) async throws -> [Product] {
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else {
            throw RequestError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw RequestError.httpStatus(http.statusCode)
        }
        return try JSONDecoder().decode(Response.self, from: data).products
    }
}
