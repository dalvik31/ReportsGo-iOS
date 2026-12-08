import Foundation
import Supabase

/// Pedidos desde Supabase (tablas `order_mains` + `order_items`, las mismas
/// que Android). Reemplaza la lectura de Firebase Database.
/// `getMainOrders()` trae las listas con sus pedidos ya cargados en
/// `orderLists`, como llegaban anidados desde Firebase, porque las
/// pantallas actuales los usan así (contador y progreso).
final class OrdersRepository: OrdersRepositoryProtocol {

    private var client: SupabaseClient { SupabaseManager.shared.client }

    // MARK: - Listas principales

    func getMainOrders() async throws -> [OrderMain] {
        let session = try await client.auth.session
        let userId = session.user.id.uuidString

        let mainDtos: [OrderMainDTO] = try await client.database
            .from("order_mains")
            .select()
            .eq("user_id", value: userId)
            .order("date_millis", ascending: false)
            .execute()
            .value

        if mainDtos.isEmpty { return [] }

        // Los pedidos de todas las listas en una sola consulta, ordenados
        // como en Android: primero los no comprados (buy ASC) y dentro de
        // cada grupo el más reciente primero (position DESC).
        let itemDtos: [OrderItemDTO] = try await client.database
            .from("order_items")
            .select()
            .eq("user_id", value: userId)
            .order("buy", ascending: true)
            .order("position", ascending: false)
            .execute()
            .value

        let itemsByMain = Dictionary(grouping: itemDtos) { $0.orderMainId }

        return mainDtos.map { mainDto in
            var main = mainDto.toDomain()
            main.orderLists = (itemsByMain[mainDto.id] ?? []).map { $0.toDomain() }
            return main
        }
    }

    func createMainOrder(_ mainOrder: OrderMain) async throws {
        let session = try await client.auth.session
        let dto = OrderMainInsertDTO(mainOrder: mainOrder, userId: session.user.id)

        try await client.database
            .from("order_mains")
            .insert(dto)
            .execute()
    }

    func updateStatusMainOrder(mainOrderId: String, status: OrderStatus) async throws {
        let session = try await client.auth.session

        try await client.database
            .from("order_mains")
            .update(OrderMainStatusUpdateDTO(status: status))
            .eq("id", value: mainOrderId)
            .eq("user_id", value: session.user.id.uuidString)
            .execute()
    }

    func deleteMainOrder(mainOrderId: String) async throws {
        let session = try await client.auth.session

        // La FK `order_items.order_main_id` es ON DELETE CASCADE: se borran
        // también sus pedidos, como el removeValue() único de Firebase.
        try await client.database
            .from("order_mains")
            .delete()
            .eq("id", value: mainOrderId)
            .eq("user_id", value: session.user.id.uuidString)
            .execute()
    }

    // MARK: - Pedidos individuales

    func getOrders(mainOrderId: String) async throws -> [Order] {
        let session = try await client.auth.session

        let dtos: [OrderItemDTO] = try await client.database
            .from("order_items")
            .select()
            .eq("user_id", value: session.user.id.uuidString)
            .eq("order_main_id", value: mainOrderId)
            .order("buy", ascending: true)
            .order("position", ascending: false)
            .execute()
            .value

        return dtos.map { $0.toDomain() }
    }

    func createOrder(_ order: Order) async throws {
        let session = try await client.auth.session
        let position = try await nextPosition(mainOrderId: order.orderListId ?? "", userId: session.user.id)
        let dto = OrderItemInsertDTO(order: order, userId: session.user.id, position: position)

        try await client.database
            .from("order_items")
            .insert(dto)
            .execute()
    }

    func updateOrder(_ order: Order) async throws {
        let session = try await client.auth.session

        try await client.database
            .from("order_items")
            .update(OrderItemUpdateDTO(order: order))
            .eq("id", value: order.orderId ?? "")
            .eq("user_id", value: session.user.id.uuidString)
            .execute()
    }

    func updateStatusOrder(orderId: String, mainOrderId: String, buy: Bool) async throws {
        let session = try await client.auth.session

        try await client.database
            .from("order_items")
            .update(OrderItemBuyUpdateDTO(buy: buy))
            .eq("id", value: orderId)
            .eq("order_main_id", value: mainOrderId)
            .eq("user_id", value: session.user.id.uuidString)
            .execute()
    }

    func deleteOrder(orderId: String, mainOrderId: String) async throws {
        let session = try await client.auth.session

        try await client.database
            .from("order_items")
            .delete()
            .eq("id", value: orderId)
            .eq("order_main_id", value: mainOrderId)
            .eq("user_id", value: session.user.id.uuidString)
            .execute()
    }

    func moveOrders(_ orders: [Order], toMainOrderId: String) async throws {
        let session = try await client.auth.session
        var position = try await nextPosition(mainOrderId: toMainOrderId, userId: session.user.id)

        for order in orders {
            try await client.database
                .from("order_items")
                .update(OrderItemMoveUpdateDTO(orderMainId: toMainOrderId, position: position))
                .eq("id", value: order.orderId ?? "")
                .eq("user_id", value: session.user.id.uuidString)
                .execute()
            position += 1
        }
    }

    // MARK: - Auxiliar

    private func nextPosition(mainOrderId: String, userId: UUID) async throws -> Int {
        let dtos: [OrderItemPositionDTO] = try await client.database
            .from("order_items")
            .select("position")
            .eq("user_id", value: userId.uuidString)
            .eq("order_main_id", value: mainOrderId)
            .order("position", ascending: false)
            .limit(1)
            .execute()
            .value

        return (dtos.first?.position ?? -1) + 1
    }
}

// MARK: - DTOs (order_mains)

private nonisolated struct OrderMainDTO: Decodable, Sendable {
    let id: UUID
    let nameOrder: String
    let orderDate: String
    let dateMillis: Int64
    let status: String
    let season: String?

    enum CodingKeys: String, CodingKey {
        case id
        case nameOrder = "name_order"
        case orderDate = "order_date"
        case dateMillis = "date_millis"
        case status
        case season
    }

    func toDomain() -> OrderMain {
        var main = OrderMain()
        main.orderId = id.uuidString
        main.nameOrder = nameOrder
        main.dateOrder = String(dateMillis)
        main.orderDate = orderDate
        main.orderStatus = OrderStatus(rawValue: status) ?? .UNKNOWN
        main.orderSeason = season.flatMap { OrderSeason(rawValue: $0) } ?? .UNKNOWN
        return main
    }
}

private nonisolated struct OrderMainInsertDTO: Encodable, Sendable {
    let id: UUID
    let userId: UUID
    let nameOrder: String
    let orderDate: String
    let dateMillis: Int64
    let status: String
    let season: String?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case nameOrder = "name_order"
        case orderDate = "order_date"
        case dateMillis = "date_millis"
        case status
        case season
    }

    init(mainOrder: OrderMain, userId: UUID) {
        self.id = UUID(uuidString: mainOrder.orderId ?? "") ?? UUID()
        self.userId = userId
        self.nameOrder = mainOrder.nameOrder ?? ""
        self.orderDate = mainOrder.orderDate ?? ""
        self.dateMillis = Int64(mainOrder.dateOrder ?? "") ?? Int64(Date().timeIntervalSince1970 * 1000)
        self.status = (mainOrder.orderStatus ?? .IN_PROGRESS) == .UNKNOWN ? OrderStatus.IN_PROGRESS.rawValue : (mainOrder.orderStatus ?? .IN_PROGRESS).rawValue
        let season = mainOrder.orderSeason ?? .UNKNOWN
        self.season = season == .UNKNOWN ? nil : season.rawValue
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(userId, forKey: .userId)
        try container.encode(nameOrder, forKey: .nameOrder)
        try container.encode(orderDate, forKey: .orderDate)
        try container.encode(dateMillis, forKey: .dateMillis)
        try container.encode(status, forKey: .status)
        if let season {
            try container.encode(season, forKey: .season)
        } else {
            try container.encodeNil(forKey: .season)
        }
    }
}

private nonisolated struct OrderMainStatusUpdateDTO: Encodable, Sendable {
    let status: String

    init(status: OrderStatus) {
        self.status = status == .UNKNOWN ? OrderStatus.IN_PROGRESS.rawValue : status.rawValue
    }
}

// MARK: - DTOs (order_items)

private nonisolated struct OrderItemDTO: Decodable, Sendable {
    let id: UUID
    let orderMainId: UUID
    let name: String
    let size: String
    let color: String
    let colorCode: String?
    let gender: String
    let description: String
    let sizeNumeric: Bool
    let buy: Bool
    let season: String?
    let clientName: String?
    let clientId: String?
    let dateMillis: Int64

    enum CodingKeys: String, CodingKey {
        case id
        case orderMainId = "order_main_id"
        case name
        case size
        case color
        case colorCode = "color_code"
        case gender
        case description
        case sizeNumeric = "size_numeric"
        case buy
        case season
        case clientName = "client_name"
        case clientId = "client_id"
        case dateMillis = "date_millis"
    }

    func toDomain() -> Order {
        var order = Order()
        order.orderId = id.uuidString
        order.orderListId = orderMainId.uuidString
        order.orderName = name
        order.orderSize = size
        order.orderColor = color
        order.orderColorCode = colorCode ?? ""
        order.orderGender = gender
        order.orderDescription = description
        order.orderSizeNumeric = sizeNumeric
        order.orderBuy = buy
        order.orderSeason = season.flatMap { OrderSeason(rawValue: $0) } ?? .UNKNOWN
        order.orderClientName = clientName ?? ""
        order.orderClientId = clientId ?? ""
        order.dateMillis = dateMillis
        return order
    }
}

private nonisolated struct OrderItemPositionDTO: Decodable, Sendable {
    let position: Int
}

private nonisolated struct OrderItemInsertDTO: Encodable, Sendable {
    let id: UUID
    let userId: UUID
    let orderMainId: String
    let position: Int
    let dateMillis: Int64
    let name: String
    let size: String
    let color: String
    let colorCode: String?
    let gender: String
    let description: String
    let sizeNumeric: Bool
    let buy: Bool
    let season: String?
    let clientName: String?
    let clientId: String?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case orderMainId = "order_main_id"
        case position
        case dateMillis = "date_millis"
        case name
        case size
        case color
        case colorCode = "color_code"
        case gender
        case description
        case sizeNumeric = "size_numeric"
        case buy
        case season
        case clientName = "client_name"
        case clientId = "client_id"
    }

    init(order: Order, userId: UUID, position: Int) {
        self.id = UUID(uuidString: order.orderId ?? "") ?? UUID()
        self.userId = userId
        self.orderMainId = order.orderListId ?? ""
        self.position = position
        self.dateMillis = order.dateMillis > 0 ? order.dateMillis : Int64(Date().timeIntervalSince1970 * 1000)
        self.name = order.orderName ?? ""
        self.size = order.orderSize ?? ""
        self.color = order.orderColor ?? ""
        self.colorCode = (order.orderColorCode ?? "").isEmpty ? nil : order.orderColorCode
        self.gender = order.orderGender ?? ""
        self.description = order.orderDescription ?? ""
        self.sizeNumeric = order.orderSizeNumeric ?? false
        self.buy = order.orderBuy ?? false
        let season = order.orderSeason ?? .UNKNOWN
        self.season = season == .UNKNOWN ? nil : season.rawValue
        self.clientName = (order.orderClientName ?? "").isEmpty ? nil : order.orderClientName
        self.clientId = (order.orderClientId ?? "").isEmpty ? nil : order.orderClientId
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(userId, forKey: .userId)
        try container.encode(orderMainId, forKey: .orderMainId)
        try container.encode(position, forKey: .position)
        try container.encode(dateMillis, forKey: .dateMillis)
        try container.encode(name, forKey: .name)
        try container.encode(size, forKey: .size)
        try container.encode(color, forKey: .color)
        if let colorCode {
            try container.encode(colorCode, forKey: .colorCode)
        } else {
            try container.encodeNil(forKey: .colorCode)
        }
        try container.encode(gender, forKey: .gender)
        try container.encode(description, forKey: .description)
        try container.encode(sizeNumeric, forKey: .sizeNumeric)
        try container.encode(buy, forKey: .buy)
        if let season {
            try container.encode(season, forKey: .season)
        } else {
            try container.encodeNil(forKey: .season)
        }
        if let clientName {
            try container.encode(clientName, forKey: .clientName)
        } else {
            try container.encodeNil(forKey: .clientName)
        }
        if let clientId {
            try container.encode(clientId, forKey: .clientId)
        } else {
            try container.encodeNil(forKey: .clientId)
        }
    }
}

private nonisolated struct OrderItemUpdateDTO: Encodable, Sendable {
    let name: String
    let size: String
    let color: String
    let colorCode: String?
    let gender: String
    let description: String
    let sizeNumeric: Bool
    let buy: Bool
    let season: String?
    let clientName: String?
    let clientId: String?

    enum CodingKeys: String, CodingKey {
        case name
        case size
        case color
        case colorCode = "color_code"
        case gender
        case description
        case sizeNumeric = "size_numeric"
        case buy
        case season
        case clientName = "client_name"
        case clientId = "client_id"
    }

    init(order: Order) {
        self.name = order.orderName ?? ""
        self.size = order.orderSize ?? ""
        self.color = order.orderColor ?? ""
        self.colorCode = (order.orderColorCode ?? "").isEmpty ? nil : order.orderColorCode
        self.gender = order.orderGender ?? ""
        self.description = order.orderDescription ?? ""
        self.sizeNumeric = order.orderSizeNumeric ?? false
        self.buy = order.orderBuy ?? false
        let season = order.orderSeason ?? .UNKNOWN
        self.season = season == .UNKNOWN ? nil : season.rawValue
        self.clientName = (order.orderClientName ?? "").isEmpty ? nil : order.orderClientName
        self.clientId = (order.orderClientId ?? "").isEmpty ? nil : order.orderClientId
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(size, forKey: .size)
        try container.encode(color, forKey: .color)
        if let colorCode {
            try container.encode(colorCode, forKey: .colorCode)
        } else {
            try container.encodeNil(forKey: .colorCode)
        }
        try container.encode(gender, forKey: .gender)
        try container.encode(description, forKey: .description)
        try container.encode(sizeNumeric, forKey: .sizeNumeric)
        try container.encode(buy, forKey: .buy)
        if let season {
            try container.encode(season, forKey: .season)
        } else {
            try container.encodeNil(forKey: .season)
        }
        if let clientName {
            try container.encode(clientName, forKey: .clientName)
        } else {
            try container.encodeNil(forKey: .clientName)
        }
        if let clientId {
            try container.encode(clientId, forKey: .clientId)
        } else {
            try container.encodeNil(forKey: .clientId)
        }
    }
}

private nonisolated struct OrderItemBuyUpdateDTO: Encodable, Sendable {
    let buy: Bool
}

private nonisolated struct OrderItemMoveUpdateDTO: Encodable, Sendable {
    let orderMainId: String
    let position: Int

    enum CodingKeys: String, CodingKey {
        case orderMainId = "order_main_id"
        case position
    }
}
