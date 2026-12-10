import SwiftUI

struct OrderMainItem: View {
    let orderMain: OrderMain

    private var total: Int {
        orderMain.orderLists.count
    }

    private var bought: Int {
        orderMain.orderLists.filter { $0.orderBuy ?? false }.count
    }

    private var pending: Int {
        total - bought
    }

    private var progressPercent: Int {
        total > 0 ? Int(Double(bought) / Double(total) * 100) : 0
    }

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(orderMain.getSeasonColor())
                .frame(width: 6)

            VStack(alignment: .leading, spacing: 11) {
                Text(displayName)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)

                Divider()

                HStack(spacing: 0) {
                    stat(value: "\(total)", label: "Pedidos")
                    statDivider
                    stat(value: "\(bought)", label: "Comprados", color: .green)
                    statDivider
                    stat(value: "\(pending)", label: "Pendientes")
                    statDivider
                    stat(value: "\(progressPercent)%", label: "Avance")
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.secondary.opacity(0.25))
        }
        .shadow(color: Color.black.opacity(0.08), radius: 4, y: 2)
    }

    private func stat(
        value: String,
        label: String,
        color: Color = .primary
    ) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)

            Text(label.uppercased())
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Color.secondary.opacity(0.25))
            .frame(width: 1, height: 34)
    }

    private var displayName: String {
        let name = (orderMain.nameOrder ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Lista sin nombre" : name
    }
}

struct OrderMainItemPreview: PreviewProvider {
    static var previews: some View {
        OrderMainItem(orderMain: OrderMain())
            .padding()
            .previewLayout(.sizeThatFits)
    }
}
