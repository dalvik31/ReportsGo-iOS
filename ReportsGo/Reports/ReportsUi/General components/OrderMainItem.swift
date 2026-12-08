import SwiftUI

struct OrderMainItem: View {
    let orderMain: OrderMain

    var body: some View {
        VStack {
            HStack {
                Circle()
                    .fill(orderMain.getSeasonColor())
                    .frame(width: 10, height: 10)

                Text(displayName)
                    .font(.headline)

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

            HStack {
                ProgressView(
                    value: orderMain.getOrderProgress(),
                    total: 100
                )

                Text("\(orderMain.orderLists.count) Pedidos")
                    .font(.subheadline)
                    .padding(.leading, 16)
            }
        }
        .background(Color.clear)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private var displayName: String {
        let name = (orderMain.nameOrder ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Lista sin nombre" : name
    }

    private var dateText: String {
        if let millis = Int64(orderMain.dateOrder ?? ""), millis > 0 {
            return String(millis).formattedDate(format: Constants.Date.FORMAT_2)
        }
        return orderMain.orderDate ?? ""
    }
}

struct OrderMainItemPreview: PreviewProvider {
    static var previews: some View {
        OrderMainItem(orderMain: OrderMain())
            .padding()
            .previewLayout(.sizeThatFits)
    }
}
