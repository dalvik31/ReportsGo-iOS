import Foundation
import Supabase

/// Ventas desde Supabase. No inserta directo en `sales`: usa la RPC
/// `create_sale_cart`, que en una sola transacción inserta las filas,
/// baja el stock y, si es a crédito, actualiza deuda y límite.
final class SalesRepository: SalesRepositoryProtocol {

    private var client: SupabaseClient { SupabaseManager.shared.client }

    func createSale(
        items: [SaleCartItem],
        client selectedClient: Client?,
        isCreditSale: Bool
    ) async throws -> CreateSaleResult {
        guard !items.isEmpty else {
            throw NSError(
                domain: "ReportsGo",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey: "La venta no tiene productos."
                ]
            )
        }

        if isCreditSale && selectedClient == nil {
            throw NSError(
                domain: "ReportsGo",
                code: 2,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Selecciona un cliente para vender a crédito."
                ]
            )
        }

        let now = Date()
        let millis = Int64(now.timeIntervalSince1970 * 1000)

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "dd / MMMM / yyyy"
        let dateDisplay = formatter.string(from: now)

        let clientId = selectedClient?.id ?? ""
        let clientUUID = UUID(uuidString: clientId)
        let clientLegacyId: String?
        if selectedClient == nil {
            // Igual que Android: venta sin cliente cae en Genérico.
            clientLegacyId = Client.genericId
        } else if clientUUID == nil {
            clientLegacyId = clientId
        } else {
            clientLegacyId = nil
        }

        let rpcItems = items.map { item in
            let productId = item.product.productId ?? ""
            let productUUID = UUID(uuidString: productId)

            return CreateSaleItemParams(
                productId: productUUID,
                productLegacyId: productUUID == nil ? productId : nil,
                productName: item.product.productName ?? "",
                priceBuy: item.product.productPriceBuy ?? 0,
                priceSale: item.product.productPriceSale ?? 0,
                quantity: item.quantity,
                imgProduct: item.product.urlImage ?? "",
                saleDateMillis: millis,
                saleDateDisplay: dateDisplay,
                nameClient: selectedClient?.clientFullName ?? ""
            )
        }

        let params = CreateSaleParams(
            items: rpcItems,
            paymentType: isCreditSale ? "CREDIT" : "CASH",
            clientId: clientUUID,
            clientLegacyId: clientLegacyId
        )

        let result: CreateSaleRPCResult = try await client.database
            .rpc("create_sale_cart", params: params)
            .execute()
            .value

        return CreateSaleResult(
            total: result.total,
            newDebt: result.newDebt
        )
    }
}

private nonisolated struct CreateSaleParams: Encodable, Sendable {
    let items: [CreateSaleItemParams]
    let paymentType: String
    let clientId: UUID?
    let clientLegacyId: String?

    enum CodingKeys: String, CodingKey {
        case items = "p_items"
        case paymentType = "p_payment_type"
        case clientId = "p_client_id"
        case clientLegacyId = "p_client_legacy_id"
    }
}

private nonisolated struct CreateSaleItemParams: Encodable, Sendable {
    let productId: UUID?
    let productLegacyId: String?
    let productName: String
    let priceBuy: Double
    let priceSale: Double
    let quantity: Int
    let imgProduct: String
    let saleDateMillis: Int64
    let saleDateDisplay: String
    let nameClient: String

    enum CodingKeys: String, CodingKey {
        case productId = "product_id"
        case productLegacyId = "product_legacy_id"
        case productName = "product_name"
        case priceBuy = "price_buy"
        case priceSale = "price_sale"
        case quantity
        case imgProduct = "img_product"
        case saleDateMillis = "sale_date_millis"
        case saleDateDisplay = "sale_date_display"
        case nameClient = "name_client"
    }
}

private nonisolated struct CreateSaleRPCResult: Decodable, Sendable {
    let saleIds: [UUID]
    let total: Double
    let newDebt: Double?

    enum CodingKeys: String, CodingKey {
        case saleIds = "sale_ids"
        case total
        case newDebt = "new_debt"
    }
}
