import Foundation
import Supabase

/// Clientes desde Supabase. Reemplaza la lectura de Firebase Database.
/// Usa la misma tabla `clients` que Android, filtrando por el usuario
/// de la sesión actual además del RLS.
final class ClientsRepository: ClientsRepositoryProtocol {

    private var client: SupabaseClient { SupabaseManager.shared.client }

    func getClients() async -> [Client] {
        do {
            let session = try await client.auth.session

            let dtos: [ClientDTO] = try await client.database
                .from("clients")
                .select()
                .eq("user_id", value: session.user.id.uuidString)
                .order("name", ascending: true)
                .execute()
                .value

            return dtos.map { $0.toDomain() }
        } catch {
            print("Error al cargar clientes: \(error.localizedDescription)")
            return []
        }
    }

    func createClient(_ client: Client) async throws {
        let session = try await self.client.auth.session
        let dto = ClientInsertDTO(client: client, userId: session.user.id)

        try await self.client.database
            .from("clients")
            .insert(dto)
            .execute()
    }

    func updateClient(_ client: Client) async throws {
        let session = try await self.client.auth.session
        let dto = ClientUpdateDTO(client: client)

        try await self.client.database
            .from("clients")
            .update(dto)
            .eq("id", value: client.id ?? "")
            .eq("user_id", value: session.user.id.uuidString)
            .execute()
    }

    func deleteClient(clientId: String) async throws {
        let session = try await client.auth.session

        try await client.database
            .from("clients")
            .delete()
            .eq("id", value: clientId)
            .eq("user_id", value: session.user.id.uuidString)
            .execute()
    }

    func getGenericTotalSold() async -> Double {
        let history = await getClientHistory(client: .generic)

        // Igual que Android: suma de ventas a genérico sin contar abonos.
        return history
            .filter { !$0.isPayment }
            .reduce(0) { $0 + $1.amount }
    }

    func getClientHistory(client: Client) async -> [ClientHistoryItem] {
        do {
            let session = try await self.client.auth.session

            let query = self.client.database
                .from("sales")
                .select(
                    "id,sale_date,sale_date_display,product_name,product_price_sale,quantity,payment_type,sale_concept"
                )
                .eq("user_id", value: session.user.id.uuidString)

            let dtos: [ClientHistoryDTO]
            if client.isGeneric {
                dtos = try await query
                    .eq("client_legacy_id", value: Client.genericId)
                    .order("sale_date", ascending: false)
                    .execute()
                    .value
            } else {
                dtos = try await query
                    .eq("client_id", value: client.id ?? "")
                    .order("sale_date", ascending: false)
                    .execute()
                    .value
            }

            return dtos.map { $0.toDomain() }
        } catch {
            print("Error al cargar historial del cliente: \(error.localizedDescription)")
            return []
        }
    }

    func registerAbono(
        client: Client,
        amount: Double,
        concept: String
    ) async throws -> Double {
        guard !client.isGeneric,
              let clientId = client.id,
              let clientUUID = UUID(uuidString: clientId)
        else {
            throw NSError(
                domain: "ReportsGo",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey: "No se puede abonar al cliente genérico."
                ]
            )
        }

        let now = Date()
        let millis = Int64(now.timeIntervalSince1970 * 1000)

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "dd / MMMM / yyyy"

        let params = RegisterAbonoParams(
            pClientId: clientUUID,
            pAmount: amount,
            pConcept: concept,
            pSaleDateMillis: millis,
            pSaleDateDisplay: formatter.string(from: now)
        )

        let result: RegisterAbonoResult = try await self.client.database
            .rpc("register_abono", params: params)
            .execute()
            .value

        return result.newDebt
    }
}

private nonisolated struct ClientDTO: Decodable, Sendable {
    let id: UUID
    let userId: UUID
    let name: String
    let lastName: String
    let detail: String
    let phone: String
    let debt: Double
    let creditLimit: Double
    let limitUsed: Double
    let dateClient: Date
    let legacyId: String?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case name
        case lastName = "last_name"
        case detail
        case phone
        case debt
        case creditLimit = "credit_limit"
        case limitUsed = "limit_used"
        case dateClient = "date_client"
        case legacyId = "legacy_id"
    }

    func toDomain() -> Client {
        Client(
            id: id.uuidString,
            dateClient: String(Int64(dateClient.timeIntervalSince1970 * 1000)),
            debt: Float(debt),
            detail: detail,
            lastNanme: lastName,
            limit: Float(creditLimit),
            name: name,
            phone: phone
        )
    }
}

private nonisolated struct ClientInsertDTO: Encodable, Sendable {
    let id: UUID
    let userId: UUID
    let name: String
    let lastName: String
    let detail: String
    let phone: String
    let debt: Double
    let creditLimit: Double
    let limitUsed: Double
    let dateClient: String
    let legacyId: String?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case name
        case lastName = "last_name"
        case detail
        case phone
        case debt
        case creditLimit = "credit_limit"
        case limitUsed = "limit_used"
        case dateClient = "date_client"
        case legacyId = "legacy_id"
    }

    init(client: Client, userId: UUID) {
        let values = ClientWriteValues(client: client)
        self.id = UUID(uuidString: client.id ?? "") ?? UUID()
        self.userId = userId
        self.name = values.name
        self.lastName = values.lastName
        self.detail = values.detail
        self.phone = values.phone
        self.debt = values.debt
        self.creditLimit = values.creditLimit
        self.limitUsed = 0
        self.dateClient = values.dateClient
        self.legacyId = nil
    }
}

private nonisolated struct ClientUpdateDTO: Encodable, Sendable {
    let name: String
    let lastName: String
    let detail: String
    let phone: String
    let debt: Double
    let creditLimit: Double
    let dateClient: String

    enum CodingKeys: String, CodingKey {
        case name
        case lastName = "last_name"
        case detail
        case phone
        case debt
        case creditLimit = "credit_limit"
        case dateClient = "date_client"
    }

    init(client: Client) {
        let values = ClientWriteValues(client: client)
        self.name = values.name
        self.lastName = values.lastName
        self.detail = values.detail
        self.phone = values.phone
        self.debt = values.debt
        self.creditLimit = values.creditLimit
        self.dateClient = values.dateClient
    }
}

private nonisolated struct ClientWriteValues: Sendable {
    let name: String
    let lastName: String
    let detail: String
    let phone: String
    let debt: Double
    let creditLimit: Double
    let dateClient: String

    init(client: Client) {
        self.name = client.name ?? ""
        self.lastName = client.lastNanme ?? ""
        self.detail = client.detail ?? ""
        self.phone = client.phone ?? ""
        self.debt = Double(client.debt ?? 0)
        self.creditLimit = Double(client.limit ?? 0)

        let millis = Int64(client.dateClient ?? "") ?? Int64(Date().timeIntervalSince1970 * 1000)
        let date = Date(timeIntervalSince1970: TimeInterval(millis) / 1000)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        self.dateClient = formatter.string(from: date)
    }
}

private nonisolated struct ClientHistoryDTO: Decodable, Sendable {
    let id: UUID
    let saleDate: Int64
    let saleDateDisplay: String
    let productName: String
    let productPriceSale: Double
    let quantity: Int
    let paymentType: String
    let saleConcept: String

    enum CodingKeys: String, CodingKey {
        case id
        case saleDate = "sale_date"
        case saleDateDisplay = "sale_date_display"
        case productName = "product_name"
        case productPriceSale = "product_price_sale"
        case quantity
        case paymentType = "payment_type"
        case saleConcept = "sale_concept"
    }

    func toDomain() -> ClientHistoryItem {
        ClientHistoryItem(
            id: id.uuidString,
            saleDateMillis: saleDate,
            saleDateDisplay: saleDateDisplay,
            productName: productName,
            productPriceSale: productPriceSale,
            quantity: quantity,
            paymentType: paymentType,
            saleConcept: saleConcept
        )
    }
}

private nonisolated struct RegisterAbonoParams: Encodable, Sendable {
    let pClientId: UUID
    let pAmount: Double
    let pConcept: String
    let pSaleDateMillis: Int64
    let pSaleDateDisplay: String

    enum CodingKeys: String, CodingKey {
        case pClientId = "p_client_id"
        case pAmount = "p_amount"
        case pConcept = "p_concept"
        case pSaleDateMillis = "p_sale_date_millis"
        case pSaleDateDisplay = "p_sale_date_display"
    }
}

private nonisolated struct RegisterAbonoResult: Decodable, Sendable {
    let saleId: UUID?
    let newDebt: Double

    enum CodingKeys: String, CodingKey {
        case saleId = "sale_id"
        case newDebt = "new_debt"
    }
}
