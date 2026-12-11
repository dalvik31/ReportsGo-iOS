import Combine
import Foundation
import StoreKit

@MainActor
final class DonationManager: ObservableObject {
    @Published private(set) var products: [StoreKit.Product] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isPurchasing = false
    @Published var errorMessage: String?
    @Published var showThanks = false

    private let productIDs = [
        "donacion_29",
        "donacion_59",
        "donacion_99"
    ]

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { [weak self] in
            for await update in StoreKit.Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    self?.showThanks = true
                }
            }
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func loadProducts() async {
        guard products.isEmpty, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            let loaded = try await StoreKit.Product.products(for: productIDs)
            products = loaded.sorted { $0.price < $1.price }
        } catch {
            errorMessage = "No se pudieron cargar las opciones de donación."
        }
    }

    func donate(_ product: StoreKit.Product) async {
        guard !isPurchasing else { return }
        isPurchasing = true
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()

            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    showThanks = true
                } else {
                    errorMessage = "La compra no se pudo verificar."
                }
            case .userCancelled:
                break
            case .pending:
                errorMessage = "Tu donación quedó pendiente de aprobación."
            @unknown default:
                break
            }
        } catch {
            errorMessage = "No se pudo completar la donación."
        }
    }
}
