//
//  OrdersRepositoryProtocol.swift
//  ReportsGo
//
//  Created by Emmanuel Pacheco on 21/11/25.
//
import Foundation

protocol ProductsRepositoryProtocol {
    func getProducts() async -> [Product]
    func createProduct(_ product: Product) async throws
    func updateProduct(_ product: Product) async throws
    func deleteProduct(productId: String) async throws
    func uploadProductImage(data: Data, replacingImageURL: String?) async throws -> String
    func deleteProductImage(imageURL: String?) async throws
}
