import Foundation
import SwiftUI

struct Product: Identifiable, Codable {
    var id: String {
        self.productId ?? ""
    }
    var productDate: String? = ""
    var productId: String? = ""
    var urlImage: String? = ""
    var productName: String? = ""
    var productDescription: String? = ""
    var productType: String? = ""
    var productPriceBuy: Double? = 0.0
    var productPriceSale: Double? = 0.0
    var productCode: String? = ""
    var productSize: String? = ""
    var productSizeNumeric: Bool? = false
    var productColor: String? = ""
    var productColorCode: String? = ""
    var inStock: Int? = 0
    var auxPrice: Double? = 0.0
    var auxStock: Int? = 0
    var talla: String? = ""
    var color: String? = ""
    var tipo_de_empaque: String? = ""
    var especificaciones_otro: String? = ""
    var typeProduct: String? = ""

    init(
        productDate: String? = "",
        productId: String? = "",
        urlImage: String? = "",
        productName: String? = "",
        productDescription: String? = "",
        productType: String? = "",
        productPriceBuy: Double? = 0.0,
        productPriceSale: Double? = 0.0,
        productCode: String? = "",
        productSize: String? = "",
        productSizeNumeric: Bool? = false,
        productColor: String? = "",
        productColorCode: String? = "",
        inStock: Int? = 0,
        auxPrice: Double? = 0.0,
        auxStock: Int? = 0,
        talla: String? = "",
        color: String? = "",
        tipo_de_empaque: String? = "",
        especificaciones_otro: String? = "",
        typeProduct: String? = ""
    ) {
        self.productDate = productDate
        self.productId = productId
        self.urlImage = urlImage
        self.productName = productName
        self.productDescription = productDescription
        self.productType = productType
        self.productPriceBuy = productPriceBuy
        self.productPriceSale = productPriceSale
        self.productCode = productCode
        self.productSize = productSize
        self.productSizeNumeric = productSizeNumeric
        self.productColor = productColor
        self.productColorCode = productColorCode
        self.inStock = inStock
        self.auxPrice = auxPrice
        self.auxStock = auxStock
        self.talla = talla
        self.color = color
        self.tipo_de_empaque = tipo_de_empaque
        self.especificaciones_otro = especificaciones_otro
        self.typeProduct = typeProduct
    }

    func getInStockBackground() -> Color {
        switch self.inStock ?? 0 {
        case 0:
            return Color.gray
        case 1...5:
            return Color.red
        case 5...10:
            return Color.yellow
        case 10...Int.max:
            return Color.green
        default:
            return Color.gray
        }
    }
}
