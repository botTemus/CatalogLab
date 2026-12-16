import Testing
@testable import CatalogLab

struct CatalogTests {
    private let catalog = Catalog(
        phones: [
            Product(id: 1, title: "iPhone 15", price: 500, thumbnail: nil),
            Product(id: 2, title: "Samsung Galaxy", price: 400, thumbnail: nil)
        ],
        accessories: [
            Product(id: 3, title: "Case", price: 20, thumbnail: nil),
            Product(id: 2, title: "Cable", price: 10, thumbnail: nil),
            Product(id: 1, title: "Charger", price: 20, thumbnail: nil)
        ]
    )

    @Test func searchIsCaseInsensitiveAndOnlyFiltersPhones() {
        #expect(catalog.matchingPhones(" IPHONE ").map(\.id) == [1])
        #expect(catalog.matchingPhones("").count == 2)
        #expect(catalog.matchingPhones("Case").isEmpty)
    }

    @Test func sortsAccessoriesByPriceInBothDirections() {
        #expect(catalog.sortedAccessories(ascending: true).map(\.id) == [2, 1, 3])
        #expect(catalog.sortedAccessories(ascending: false).map(\.id) == [1, 3, 2])
    }
}
