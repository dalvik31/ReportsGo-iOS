import SwiftUI

struct OrderItem: View {
    let order: Order
    var isSelected: Bool = false

    private var isBought: Bool {
        order.orderBuy ?? false
    }

    private var sizes: [String] {
        parseList(order.orderSize)
    }

    private var colors: [(name: String, code: String)] {
        let names = parseList(order.orderColor)
        let codes = (order.orderColorCode ?? "")
            .split(separator: ",", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }

        return names.enumerated().map { index, name in
            (name, index < codes.count ? codes[index] : "")
        }
    }

    private var firstColor: Color {
        guard let code = colors.first?.code, !code.isEmpty else {
            return Color.secondary.opacity(0.4)
        }
        return Color(orderItemHex: code)
    }

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(isBought ? Color.green : firstColor)
                .frame(width: 6)

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top, spacing: 8) {
                    if isBought {
                        Image(systemName: "checkmark")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .frame(width: 24, height: 24)
                            .background(Color.green)
                            .clipShape(Circle())
                    } else if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.accentColor)
                    }

                    Text(order.orderName ?? "")
                        .font(.headline)
                        .foregroundStyle(Color.PrimaryBlack)

                    Spacer()

                    if !dateText.isEmpty {
                        Text(dateText)
                            .font(.caption)
                            .foregroundColor(Color.PrimaryWhite)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.PrimaryBlack)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }

                if !(order.orderDescription ?? "").isEmpty {
                    Text(order.orderDescription ?? "")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                FlowLayout(spacing: 6) {
                    ForEach(sizes, id: \.self) { size in
                        pill(title: size)
                    }

                    ForEach(colors, id: \.name) { color in
                        pill(title: color.name, colorCode: color.code)
                    }

                    if !(order.orderGender ?? "").isEmpty {
                        pill(title: order.orderGender ?? "")
                    }
                }

                if order.orderClientName?.isEmpty == false {
                    Text("Cliente: \(order.orderClientName ?? "")")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.accentColor)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            isBought
                ? Color.green.opacity(0.10)
                : Color(.secondarySystemBackground)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(
                    isSelected
                        ? Color.accentColor
                        : Color.secondary.opacity(0.25),
                    lineWidth: isSelected ? 2 : 1
                )
        }
        .shadow(color: Color.black.opacity(0.08), radius: 4, y: 2)
    }

    private func pill(title: String, colorCode: String? = nil) -> some View {
        HStack(spacing: 5) {
            if let colorCode {
                Circle()
                    .fill(Color(orderItemHex: colorCode))
                    .overlay {
                        Circle()
                            .stroke(Color.secondary.opacity(0.4))
                    }
                    .frame(width: 10, height: 10)
            }

            Text(title)
                .font(.caption)
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Color(.systemBackground))
        .clipShape(Capsule())
        .overlay {
            Capsule()
                .stroke(Color.secondary.opacity(0.25))
        }
    }

    private func parseList(_ value: String?) -> [String] {
        (value ?? "")
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var dateText: String {
        guard order.dateMillis > 0 else { return "" }
        return String(order.dateMillis).formattedDate(
            format: Constants.Date.FORMAT_2
        )
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }

        return CGSize(
            width: maxWidth == .infinity ? x : maxWidth,
            height: y + rowHeight
        )
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: x, y: y),
                proposal: ProposedViewSize(size)
            )
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

private extension Color {
    init(orderItemHex hex: String) {
        let cleanHex = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")

        var value: UInt64 = 0
        Scanner(string: cleanHex).scanHexInt64(&value)

        let red = Double((value >> 16) & 0xFF) / 255
        let green = Double((value >> 8) & 0xFF) / 255
        let blue = Double(value & 0xFF) / 255

        self.init(red: red, green: green, blue: blue)
    }
}

struct OrderItemPreview: PreviewProvider {
    static var previews: some View {
        OrderItem(order: Order())
            .padding()
            .previewLayout(.sizeThatFits)
    }
}
