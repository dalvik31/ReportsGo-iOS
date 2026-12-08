import Combine
import Foundation

@MainActor
class SalesViewModel: ObservableObject {
    @Published var cartItems: [SaleCartItem] = []
    @Published var selectedClient: Client?
    @Published var isSaving: Bool = false

    private let salesRepository: SalesRepositoryProtocol

    init(salesRepository: SalesRepositoryProtocol? = nil) {
        self.salesRepository = salesRepository ?? SalesRepository()
    }

    var totalSale: Double {
        cartItems.reduce(0) { $0 + $1.total }
    }

    func quantity(for product: Product) -> Int {
        cartItems.first { $0.id == product.id }?.quantity ?? 0
    }

    func addProduct(_ product: Product) {
        guard (product.inStock ?? 0) > 0 else { return }

        if let index = cartItems.firstIndex(where: { $0.id == product.id }) {
            incrementProduct(at: index)
        } else {
            cartItems.append(SaleCartItem(product: product, quantity: 1))
        }
    }

    func incrementProduct(_ item: SaleCartItem) {
        guard let index = cartItems.firstIndex(where: { $0.id == item.id }) else {
            return
        }
        incrementProduct(at: index)
    }

    func decrementProduct(_ item: SaleCartItem) {
        guard let index = cartItems.firstIndex(where: { $0.id == item.id }) else {
            return
        }

        if cartItems[index].quantity > 1 {
            cartItems[index].quantity -= 1
        } else {
            cartItems.remove(at: index)
        }
    }

    func removeProduct(_ item: SaleCartItem) {
        cartItems.removeAll { $0.id == item.id }
    }

    func saveSale(isCreditSale: Bool) async throws -> CreateSaleResult {
        isSaving = true
        defer { isSaving = false }

        let result = try await salesRepository.createSale(
            items: cartItems,
            client: selectedClient,
            isCreditSale: isCreditSale
        )

        cartItems = []
        selectedClient = nil
        return result
    }

    private func incrementProduct(at index: Int) {
        let stock = cartItems[index].product.inStock ?? 0
        guard cartItems[index].quantity < stock else { return }
        cartItems[index].quantity += 1
    }
}
