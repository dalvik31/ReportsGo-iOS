import SwiftUI

struct OrderItem: View {
    let order: Order
    var isSelected: Bool = false

    var body: some View {
        VStack {
            HStack {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                }

                Text(order.orderName ?? "")
                    .font(.headline)
                    .foregroundStyle(
                        order.orderBuy ?? false
                            ? Color.PrimaryBlack.opacity(0.5)
                            : Color.PrimaryBlack
                    )
                    .strikethrough(order.orderBuy ?? false)

                Spacer()

                ZStack(alignment: .center) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.PrimaryBlack)
                        .frame(height: 25)

                    Text(dateText)
                        .font(.caption)
                        .foregroundColor(Color.PrimaryWhite)
                        .padding(.horizontal, 8)
                }
                .fixedSize()
            }
            .padding(.bottom, 20)

            OrderText(
                text: "Descripción: \(order.orderDescription ?? "")",
                orderBuy: order.orderBuy ?? false
            )
            OrderText(
                text: "Talla: \(order.orderSize ?? "")",
                orderBuy: order.orderBuy ?? false
            )
            OrderText(
                text: "Color: \(order.orderColor ?? "")",
                orderBuy: order.orderBuy ?? false
            )
            OrderText(
                text: "Género: \(order.orderGender ?? "")",
                orderBuy: order.orderBuy ?? false
            )

            if order.orderClientName?.isEmpty == false {
                OrderText(
                    text: "Cliente: \(order.orderClientName ?? "")",
                    orderBuy: order.orderBuy ?? false
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.clear)
    }

    private var dateText: String {
        guard order.dateMillis > 0 else { return "" }
        return String(order.dateMillis).formattedDate(
            format: Constants.Date.FORMAT_2
        )
    }
}

struct OrderItemPreview: PreviewProvider {
    static var previews: some View {
        OrderItem(order: Order())
            .padding()
            .previewLayout(.sizeThatFits)
    }
}
