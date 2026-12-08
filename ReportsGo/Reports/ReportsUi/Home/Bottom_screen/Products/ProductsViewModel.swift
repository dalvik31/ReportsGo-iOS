import Combine
import Foundation
import SwiftUI

@MainActor
class ProductsViewModel: ObservableObject {
    @Published var isLoading: Bool = false
    @Published var products: [Product] = []

    private let productsRepository: ProductsRepositoryProtocol

    init(productsRepository: ProductsRepositoryProtocol? = nil) {
        let repository = productsRepository ?? ProductsRepository()
        self.productsRepository = repository
    }

    func getProducts() async {
        isLoading = true
        defer { isLoading = false }

        products = await productsRepository.getProducts()
    }

    func createProduct(_ product: Product, imageData: Data) async throws {
        var newProduct = product
        let imageURL = try await productsRepository.uploadProductImage(
            data: imageData,
            replacingImageURL: nil
        )
        newProduct.urlImage = imageURL

        do {
            try await productsRepository.createProduct(newProduct)
        } catch {
            // Si falla el alta, se borra la foto recién subida para no
            // dejar imágenes huérfanas en Storage.
            try? await productsRepository.deleteProductImage(imageURL: imageURL)
            throw error
        }

        await getProducts()
    }

    func updateProduct(_ product: Product, imageData: Data?) async throws {
        var updatedProduct = product

        if let imageData {
            updatedProduct.urlImage = try await productsRepository.uploadProductImage(
                data: imageData,
                replacingImageURL: product.urlImage
            )
        }

        try await productsRepository.updateProduct(updatedProduct)
        await getProducts()
    }

    func deleteProduct(_ product: Product) async throws {
        guard let productId = product.productId, !productId.isEmpty else {
            return
        }

        try await productsRepository.deleteProduct(productId: productId)

        // Igual que Android: si la foto ya no existe en Storage, eso no
        // bloquea el borrado del producto.
        try? await productsRepository.deleteProductImage(imageURL: product.urlImage)

        await getProducts()
    }
}
