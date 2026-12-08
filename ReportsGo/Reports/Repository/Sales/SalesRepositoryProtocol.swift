import Foundation

struct SaleCartItem: Identifiable {
    let product: Product
    var quantity: Int

    var id: String {
        product.id
    }

    var total: Double {
        (product.productPriceSale ?? 0) * Double(quantity)
    }
}

struct CreateSaleResult {
    let total: Double
    let newDebt: Double?
}

protocol SalesRepositoryProtocol {
    func createSale(
        items: [SaleCartItem],
        client: Client?,
        isCreditSale: Bool
    ) async throws -> CreateSaleResult
}
