import Foundation
import SwiftUI

struct Client: Identifiable, Codable {
    /// Igual que Android: las ventas sin cliente quedan bajo este id en
    /// `sales.client_legacy_id`. No es una fila real de la tabla `clients`.
    static let genericId = "Genérico"
    
    static let genericName = "Cliente de Contado"

    static var generic: Client {
        Client(id: genericId, name: genericId)
    }

    var isGeneric: Bool {
        id == Self.genericId
    }

    var id: String? = ""
    var clientFullName: String {
        "\(self.name ?? "") \(self.lastNanme ?? "")"
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    var clientPhoneNumber: String {
        self.phone ?? ""
    }
    var dateClient: String? = ""
    var debt: Float? = 0
    var detail: String? = ""
    var lastNanme: String? = ""
    var limit: Float? = 0.0
    var name: String? = ""
    var phone: String? = ""

    init(
        id: String? = "",
        dateClient: String? = "",
        debt: Float? = 0,
        detail: String? = "",
        lastNanme: String? = "",
        limit: Float? = 0.0,
        name: String? = "",
        phone: String? = ""
    ) {
        self.id = id
        self.dateClient = dateClient
        self.debt = debt
        self.detail = detail
        self.lastNanme = lastNanme
        self.limit = limit
        self.name = name
        self.phone = phone
    }

    func getClientCreditLimitRiskColor() -> Color {
        switch self.geProgressCreditLimit() {
        case 0.0001...0.4:
            return Color.PrimaryBlack
        case 0.4...0.8:
            return Color.yellow
        case 0.8...1.0:
            return Color.red
        default:
            return Color.PrimaryBlack
        }
    }

    func geProgressCreditLimit() -> Float {
        let debt = self.debt ?? 0
        let limit = self.limit ?? 0

        guard debt > 0, limit > 0 else { return 0 }
        return debt / limit
    }
}

/// Una fila del historial del cliente (tabla `sales`): venta o abono.
struct ClientHistoryItem: Identifiable {
    let id: String
    let saleDateMillis: Int64
    let saleDateDisplay: String
    let productName: String
    let productPriceSale: Double
    let quantity: Int
    let paymentType: String
    let saleConcept: String

    var isPayment: Bool {
        paymentType == "PAY"
    }

    var title: String {
        if isPayment {
            return saleConcept.isEmpty ? "Sin concepto" : saleConcept
        }
        return productName.isEmpty ? "Venta" : productName
    }

    var amount: Double {
        if isPayment || quantity <= 0 {
            return productPriceSale
        }
        return productPriceSale * Double(quantity)
    }

    var paymentTypeText: String {
        switch paymentType {
        case "PAY":
            return "Abono"
        case "CREDIT":
            return "Crédito"
        case "CASH":
            return "Contado"
        default:
            return "Venta"
        }
    }
}
