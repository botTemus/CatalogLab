import Foundation

struct Product: Decodable {
    let id: Int
    let title: String
    let price: Double
    let thumbnail: URL?
}

struct Catalog {
    let phones: [Product]
    let accessories: [Product]

    func matchingPhones(_ query: String) -> [Product] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return term.isEmpty ? phones : phones.filter {
            $0.title.localizedCaseInsensitiveContains(term)
        }
    }

    func sortedAccessories(ascending: Bool) -> [Product] {
        accessories.sorted { first, second in
            if first.price == second.price { return first.id < second.id }
            return ascending ? first.price < second.price : first.price > second.price
        }
    }
}
