import Foundation

/// Pedido individual sin depender de Firebase.
/// Equivale a una fila de la tabla `order_items` de Supabase.
/// `dateMillis` es el millis de creación del pedido (igual que en Android
/// desde el 3 dic 2026); se fija al crear y no se toca al editar ni al mover.
struct Order: Identifiable, Codable {
    var orderId: String? = ""
    var id: String {
        self.orderId ?? ""
    }
    var orderBuy: Bool? = false
    var orderColor: String? = ""
    var orderColorCode: String? = ""
    var orderDescription: String? = ""
    var orderGender: String? = ""
    var orderListId: String? = ""
    var orderName: String? = ""
    var orderSeason: OrderSeason? = OrderSeason.UNKNOWN
    var orderSizeNumeric: Bool? = false
    var orderSize: String? = ""
    var orderClientName: String? = ""
    var orderClientId: String? = ""
    var dateMillis: Int64 = 0

    init() {
        self.orderId = ""
        self.orderName = "Primer pedido"
        self.orderBuy = false
        self.orderColor = ""
        self.orderColorCode = ""
        self.orderDescription = ""
        self.orderGender = ""
        self.orderListId = ""
        self.orderSeason = OrderSeason.UNKNOWN
        self.orderSizeNumeric = false
        self.orderSize = ""
        self.orderClientId = ""
        self.orderClientName = ""
        self.dateMillis = 0
    }
}
