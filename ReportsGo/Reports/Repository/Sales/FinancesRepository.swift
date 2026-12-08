import Foundation
import Supabase

/// Finanzas desde Supabase: solo lectura sobre la tabla `sales`, igual
/// que Android. Filtra por el usuario de la sesión además del RLS.
final class FinancesRepository: FinancesRepositoryProtocol {

    private var client: SupabaseClient { SupabaseManager.shared.client }

    func getFinances(
        initialMillis: Int64,
        finalMillis: Int64
    ) async throws -> [Sale] {
        let session = try await client.auth.session

        let dtos: [SaleDTO] = try await client.database
            .from("sales")
            .select(
                "id,sale_date,sale_date_display,product_name,product_price_buy,product_price_sale,img_product,name_client,quantity,is_cancel_sale,payment_type,sale_concept"
            )
            .eq("user_id", value: session.user.id.uuidString)
            .gte("sale_date", value: String(initialMillis))
            .lt("sale_date", value: String(finalMillis))
            .order("sale_date", ascending: true)
            .execute()
            .value

        // Segundo filtro local, como el arreglo final de Android: aunque
        // la consulta devolviera algo fuera del rango, no entra a la lista.
        return dtos
            .filter { $0.saleDate >= initialMillis && $0.saleDate < finalMillis }
            .map { $0.toDomain() }
    }
}

private nonisolated struct SaleDTO: Decodable, Sendable {
    let id: String
    let saleDate: Int64
    let saleDateDisplay: String
    let productName: String
    let productPriceBuy: Double
    let productPriceSale: Double
    let imgProduct: String
    let nameClient: String
    let quantity: Int
    let isCancelSale: Bool
    let paymentType: String
    let saleConcept: String

    enum CodingKeys: String, CodingKey {
        case id
        case saleDate = "sale_date"
        case saleDateDisplay = "sale_date_display"
        case productName = "product_name"
        case productPriceBuy = "product_price_buy"
        case productPriceSale = "product_price_sale"
        case imgProduct = "img_product"
        case nameClient = "name_client"
        case quantity
        case isCancelSale = "is_cancel_sale"
        case paymentType = "payment_type"
        case saleConcept = "sale_concept"
    }

    func toDomain() -> Sale {
        Sale(
            id: id,
            saleDateMillis: saleDate,
            saleDateDisplay: saleDateDisplay,
            productName: productName,
            productPriceBuy: productPriceBuy,
            productPriceSale: productPriceSale,
            imgProduct: imgProduct,
            nameClient: nameClient,
            quantity: quantity,
            isCancelSale: isCancelSale,
            paymentType: PaymentType(value: paymentType),
            saleConcept: saleConcept
        )
    }
}
