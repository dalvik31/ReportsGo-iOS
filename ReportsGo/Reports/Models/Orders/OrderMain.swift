import Foundation
import SwiftUI

/// Lista de pedidos ("main order") sin depender de Firebase.
/// Equivale a una fila de la tabla `order_mains` de Supabase, con sus
/// pedidos individuales ya cargados en `orderLists` (tabla `order_items`),
/// igual que llegaban anidados desde Firebase Database.
struct OrderMain: Identifiable, Codable {
    var orderId: String? = ""
    var id: String {
        self.orderId ?? ""
    }
    var nameOrder: String? = ""
    var dateOrder: String? = ""
    var orderDate: String? = ""
    var orderStatus: OrderStatus? = OrderStatus.UNKNOWN
    var orderSeason: OrderSeason? = OrderSeason.UNKNOWN
    var orderLists: [Order] = []

    init() {
        self.orderId = ""
        self.nameOrder = "Primer pedido"
        self.dateOrder = ""
        self.orderDate = ""
        self.orderStatus = OrderStatus.UNKNOWN
        self.orderSeason = OrderSeason.UNKNOWN
    }

    func getOrderProgress() -> Float {
        let completed = self.orderLists.filter { $0.orderBuy ?? false }.count
        let total = self.orderLists.count
        let progress = total > 0 ? Double(completed) / Double(total) : 0
        return Float(progress * 100.0) as Float
    }

    func getSeasonColor() -> Color {
        switch self.orderSeason ?? .UNKNOWN {
        case .FALL:
            return Color.brown
        case .SPRING:
            return Color.green
        case .UNKNOWN:
            return Color.gray
        }
    }
}
