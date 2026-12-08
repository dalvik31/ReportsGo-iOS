import Foundation
import Supabase

/// Productos desde Supabase. Reemplaza Firebase Database y Storage.
/// Usa la misma tabla `products` y el mismo bucket que Android,
/// filtrando por el usuario de la sesión actual además del RLS.
final class ProductsRepository: ProductsRepositoryProtocol {

    private let bucketProducts = "Product Image"
    private var client: SupabaseClient { SupabaseManager.shared.client }

    func getProducts() async -> [Product] {
        do {
            let session = try await client.auth.session

            let dtos: [ProductDTO] = try await client.database
                .from("products")
                .select()
                .eq("user_id", value: session.user.id.uuidString)
                .order("date", ascending: false)
                .execute()
                .value

            return dtos.map { $0.toDomain() }
        } catch {
            print("Error al cargar productos: \(error.localizedDescription)")
            return []
        }
    }

    func createProduct(_ product: Product) async throws {
        let session = try await client.auth.session
        let dto = ProductInsertDTO(product: product, userId: session.user.id)

        try await client.database
            .from("products")
            .insert(dto)
            .execute()
    }

    func updateProduct(_ product: Product) async throws {
        let session = try await client.auth.session
        let dto = ProductUpdateDTO(product: product)

        try await client.database
            .from("products")
            .update(dto)
            .eq("id", value: product.productId ?? "")
            .eq("user_id", value: session.user.id.uuidString)
            .execute()
    }

    func deleteProduct(productId: String) async throws {
        let session = try await client.auth.session

        try await client.database
            .from("products")
            .delete()
            .eq("id", value: productId)
            .eq("user_id", value: session.user.id.uuidString)
            .execute()
    }

    func uploadProductImage(data: Data, replacingImageURL: String?) async throws -> String {
        let session = try await client.auth.session
        let path = resolveImagePath(
            replacingImageURL: replacingImageURL,
            userId: session.user.id.uuidString
        )

        if replacingImageURL?.isEmpty == false {
            // Igual que Android: al reemplazar se borra primero el archivo
            // viejo y se sube el nuevo con el mismo nombre, para no dejar
            // imágenes huérfanas en Storage.
            _ = try await client.storage
                .from(bucketProducts)
                .remove(paths: [path])
        }

        _ = try await client.storage
            .from(bucketProducts)
            .upload(
                path: path,
                file: data,
                options: FileOptions(
                    cacheControl: "3600",
                    contentType: "image/jpeg",
                    upsert: false
                )
            )

        let publicURL = try client.storage
            .from(bucketProducts)
            .getPublicURL(path: path)

        // La URL no cambia al reemplazar la foto; el parámetro anti-caché
        // obliga a descargar la imagen nueva.
        let millis = Int64(Date().timeIntervalSince1970 * 1000)
        return "\(publicURL.absoluteString)?t=\(millis)"
    }

    func deleteProductImage(imageURL: String?) async throws {
        guard let path = supabaseImagePath(from: imageURL) else { return }

        _ = try await client.storage
            .from(bucketProducts)
            .remove(paths: [path])
    }

    private func resolveImagePath(replacingImageURL: String?, userId: String) -> String {
        if let path = supabaseImagePath(from: replacingImageURL) {
            return path
        }

        let raw = replacingImageURL?
            .replacingOccurrences(of: "%20", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let fileName = raw
            .components(separatedBy: "/")
            .last?
            .components(separatedBy: "?")
            .first?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if !fileName.isEmpty {
            return "\(userId)/\(fileName)"
        }

        let millis = Int64(Date().timeIntervalSince1970 * 1000)
        return "\(userId)/\(millis).jpg"
    }

    private func supabaseImagePath(from imageURL: String?) -> String? {
        let raw = imageURL?
            .replacingOccurrences(of: "%20", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let marker = "/object/public/\(bucketProducts)/"

        guard let range = raw.range(of: marker) else { return nil }

        let path = String(raw[range.upperBound...])
            .components(separatedBy: "?")
            .first?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        return path.isEmpty ? nil : path
    }
}

private nonisolated struct ProductDTO: Decodable, Sendable {
    let id: UUID
    let userId: UUID
    let name: String
    let description: String
    let type: String
    let priceBuy: Double
    let price: Double
    let code: String
    let size: String
    let sizeNumeric: Bool
    let color: String
    let colorCode: String
    let stock: Int
    let image: String?
    let date: Date
    let legacyId: String?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case name
        case description
        case type
        case priceBuy = "pricebuy"
        case price
        case code
        case size
        case sizeNumeric = "size_numeric"
        case color
        case colorCode = "color_code"
        case stock
        case image
        case date
        case legacyId = "legacy_id"
    }

    func toDomain() -> Product {
        Product(
            productDate: String(Int64(date.timeIntervalSince1970 * 1000)),
            productId: id.uuidString,
            urlImage: image ?? "",
            productName: name,
            productDescription: description,
            productType: type,
            productPriceBuy: priceBuy,
            productPriceSale: price,
            productCode: code,
            productSize: size,
            productSizeNumeric: sizeNumeric,
            productColor: color,
            productColorCode: colorCode,
            inStock: stock,
            talla: size,
            color: color
        )
    }
}

private nonisolated struct ProductInsertDTO: Encodable, Sendable {
    let id: UUID
    let userId: UUID
    let name: String
    let description: String
    let type: String
    let priceBuy: Double
    let price: Double
    let code: String
    let size: String
    let sizeNumeric: Bool
    let color: String
    let colorCode: String
    let stock: Int
    let image: String?
    let date: String
    let legacyId: String?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case name
        case description
        case type
        case priceBuy = "pricebuy"
        case price
        case code
        case size
        case sizeNumeric = "size_numeric"
        case color
        case colorCode = "color_code"
        case stock
        case image
        case date
        case legacyId = "legacy_id"
    }

    init(product: Product, userId: UUID) {
        let values = ProductWriteValues(product: product)
        self.id = UUID(uuidString: product.productId ?? "") ?? UUID()
        self.userId = userId
        self.name = values.name
        self.description = values.description
        self.type = values.type
        self.priceBuy = values.priceBuy
        self.price = values.price
        self.code = values.code
        self.size = values.size
        self.sizeNumeric = values.sizeNumeric
        self.color = values.color
        self.colorCode = values.colorCode
        self.stock = values.stock
        self.image = values.image
        self.date = values.date
        self.legacyId = nil
    }
}

private nonisolated struct ProductUpdateDTO: Encodable, Sendable {
    let name: String
    let description: String
    let type: String
    let priceBuy: Double
    let price: Double
    let code: String
    let size: String
    let sizeNumeric: Bool
    let color: String
    let colorCode: String
    let stock: Int
    let image: String?
    let date: String

    enum CodingKeys: String, CodingKey {
        case name
        case description
        case type
        case priceBuy = "pricebuy"
        case price
        case code
        case size
        case sizeNumeric = "size_numeric"
        case color
        case colorCode = "color_code"
        case stock
        case image
        case date
    }

    init(product: Product) {
        let values = ProductWriteValues(product: product)
        self.name = values.name
        self.description = values.description
        self.type = values.type
        self.priceBuy = values.priceBuy
        self.price = values.price
        self.code = values.code
        self.size = values.size
        self.sizeNumeric = values.sizeNumeric
        self.color = values.color
        self.colorCode = values.colorCode
        self.stock = values.stock
        self.image = values.image
        self.date = values.date
    }
}

private nonisolated struct ProductWriteValues: Sendable {
    let name: String
    let description: String
    let type: String
    let priceBuy: Double
    let price: Double
    let code: String
    let size: String
    let sizeNumeric: Bool
    let color: String
    let colorCode: String
    let stock: Int
    let image: String?
    let date: String

    init(product: Product) {
        self.name = (product.productName ?? "").lowercased()
        self.description = product.productDescription ?? ""
        self.type = product.productType ?? ""
        self.priceBuy = product.productPriceBuy ?? 0
        self.price = product.productPriceSale ?? 0
        self.code = product.productCode ?? ""

        let talla = product.talla ?? ""
        self.size = talla.isEmpty ? (product.productSize ?? "") : talla
        self.sizeNumeric = product.productSizeNumeric ?? false

        let productColor = product.productColor ?? ""
        self.color = productColor.isEmpty ? (product.color ?? "") : productColor
        self.colorCode = product.productColorCode ?? ""
        self.stock = product.inStock ?? 0

        let image = product.urlImage ?? ""
        self.image = image.isEmpty ? nil : image

        let millis = Int64(product.productDate ?? "") ?? Int64(Date().timeIntervalSince1970 * 1000)
        let productDate = Date(timeIntervalSince1970: TimeInterval(millis) / 1000)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        self.date = formatter.string(from: productDate)
    }
}
