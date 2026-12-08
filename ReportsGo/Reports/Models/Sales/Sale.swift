import Foundation

enum PaymentType: String {
    case CASH
    case CREDIT
    case PAY
    case UNKNOWN

    init(value: String) {
        self = PaymentType(rawValue: value) ?? .UNKNOWN
    }

    var displayName: String {
        switch self {
        case .CASH:
            return "Contado"
        case .CREDIT:
            return "Crédito"
        case .PAY:
            return "Abono"
        case .UNKNOWN:
            return "Desconocido"
        }
    }
}

/// Una fila de la tabla `sales`: un producto vendido o un abono.
struct Sale: Identifiable {
    let id: String
    let saleDateMillis: Int64
    let saleDateDisplay: String
    let productName: String
    let productPriceBuy: Double
    let productPriceSale: Double
    let imgProduct: String
    let nameClient: String
    let quantity: Int
    let isCancelSale: Bool
    let paymentType: PaymentType
    let saleConcept: String

    var title: String {
        if paymentType == .PAY {
            return saleConcept.isEmpty ? "Abono" : saleConcept
        }
        return productName.isEmpty ? "Venta" : productName
    }

    /// Importe de la fila. Los precios guardados son unitarios; en un
    /// abono, `productPriceSale` ya es el monto completo y quantity es 0.
    var amount: Double {
        if paymentType == .PAY || quantity <= 0 {
            return productPriceSale
        }
        return productPriceSale * Double(quantity)
    }

    var investment: Double {
        if paymentType == .PAY || quantity <= 0 {
            return productPriceBuy
        }
        return productPriceBuy * Double(quantity)
    }
}
