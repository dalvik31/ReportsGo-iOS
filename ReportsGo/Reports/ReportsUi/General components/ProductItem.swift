import SwiftUI

struct ProductItem: View {
    let product: Product

    private var productColor: Color {
        if let code = product.productColorCode, !code.isEmpty {
            return Color(code)
        }
        return .gray
    }

    private var detailText: String {
        let size = product.talla?.isEmpty == false
            ? (product.talla ?? "")
            : (product.productSize ?? "")
        let color = product.productColor?.isEmpty == false
            ? (product.productColor ?? "")
            : (product.color ?? "")
        let gender = product.productType ?? ""

        return [size, color, gender]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Color.clear
                .aspectRatio(4 / 5, contentMode: .fit)
                .background(
                    LinearGradient(
                        colors: [
                            productColor.opacity(0.35),
                            productColor.opacity(0.12)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    AsyncImage(url: URL(string: product.urlImage ?? "")) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        case .failure:
                            Image(systemName: "cart")
                                .font(.largeTitle)
                                .foregroundColor(.secondary)
                        default:
                            ProgressView()
                        }
                    }
                }
                .overlay(alignment: .topLeading) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(product.getInStockBackground())
                            .frame(width: 7, height: 7)

                        Text("\(product.inStock ?? 0)")
                            .font(.caption)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(8)
                }
                .overlay(alignment: .bottomTrailing) {
                    Text(
                        "\(product.productPriceSale ?? 0, format: .currency(code: "MXN"))"
                    )
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(Color.PrimaryWhite)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.PrimaryBlack, in: Capsule())
                    .padding(10)
                }
                .clipShape(RoundedRectangle(cornerRadius: 20))

            VStack(alignment: .leading, spacing: 1) {
                Text(product.productName ?? "")
                    .font(.headline)
                    .lineLimit(2)

        
            }
            .padding(.horizontal, 2)
        }
        .padding(10)
        .background(
            LinearGradient(
                colors: [
                    productColor.opacity(0.22),
                    productColor.opacity(0.08)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24)
        )
        .padding(.bottom, 10)
    }
}
