import SwiftUI

struct FinancesScreen: View {
    @EnvironmentObject var financesViewModel: FinancesViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                summary

                HStack(spacing: 12) {
                    DatePicker(
                        "Desde",
                        selection: $financesViewModel.initialDate,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)

                    DatePicker(
                        "Hasta",
                        selection: $financesViewModel.finalDate,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)
                }
                .padding(.horizontal)

                if let errorMessage = financesViewModel.errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .padding(.horizontal)
                }

                if financesViewModel.financesList.isEmpty
                    && !financesViewModel.isLoading {
                    Spacer()
                    Image(systemName: "chart.bar")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("Sin ventas en este rango")
                        .foregroundColor(.secondary)
                    Spacer()
                } else {
                    List(financesViewModel.financesList) { sale in
                        FinanceItem(sale: sale)
                            .listRowSeparator(.hidden)
                    }
                    .listStyle(.plain)
                    .refreshable {
                        await financesViewModel.loadFinances()
                    }
                }
            }
            .navigationTitle("Finanzas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") {
                        dismiss()
                    }
                }
            }
            .overlay {
                if financesViewModel.isLoading {
                    LoadingView()
                }
            }
            .onAppear {
                load()
            }
            .onChange(of: financesViewModel.initialDate) { _ in
                load()
            }
            .onChange(of: financesViewModel.finalDate) { _ in
                load()
            }
        }
    }

    private var summary: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ],
            spacing: 8
        ) {
            summaryItem(
                title: "Productos",
                value: "\(financesViewModel.financesList.count)",
                icon: "cart"
            )
            summaryItem(
                title: "Ventas",
                value: money(financesViewModel.totalSales),
                icon: "dollarsign.circle"
            )
            summaryItem(
                title: "Inversión",
                value: money(financesViewModel.totalInvestment),
                icon: "arrow.down.circle"
            )
            summaryItem(
                title: "Ganancias",
                value: money(financesViewModel.totalProfit),
                icon: "chart.line.uptrend.xyaxis"
            )
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private func summaryItem(
        title: String,
        value: String,
        icon: String
    ) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.subheadline)
                .fontWeight(.bold)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.secondary.opacity(0.12))
        .cornerRadius(10)
    }

    private func money(_ value: Double) -> String {
        value.formatted(.currency(code: "MXN"))
    }

    private func load() {
        Task {
            await financesViewModel.loadFinances()
        }
    }
}

private struct FinanceItem: View {
    let sale: Sale

    var body: some View {
        HStack(spacing: 12) {
            image
                .frame(width: 56, height: 56)
                .cornerRadius(10)

            VStack(alignment: .leading, spacing: 3) {
                Text(sale.title)
                    .font(.headline)
                    .lineLimit(1)

                if !sale.nameClient.isEmpty {
                    Text(sale.nameClient)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                HStack(spacing: 6) {
                    Text(sale.paymentType.displayName)
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(badgeColor)
                        .cornerRadius(8)

                    if sale.quantity > 1 {
                        Text("x\(sale.quantity)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Text(dateText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Text(sale.amount, format: .currency(code: "MXN"))
                .font(.headline)
        }
        .padding(.vertical, 4)
        .opacity(sale.isCancelSale ? 0.4 : 1)
    }

    @ViewBuilder
    private var image: some View {
        if sale.paymentType == .PAY {
            ZStack {
                Color.green.opacity(0.15)
                Image(systemName: "dollarsign.circle.fill")
                    .font(.system(size: 30))
                    .foregroundColor(.green)
            }
        } else if let url = URL(string: sale.imgProduct),
                  !sale.imgProduct.isEmpty {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                default:
                    placeholder
                }
            }
            .clipped()
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        ZStack {
            Color.secondary.opacity(0.12)
            Image(systemName: "cart")
                .foregroundColor(.secondary)
        }
    }

    private var badgeColor: Color {
        switch sale.paymentType {
        case .PAY, .CASH:
            return .green
        case .CREDIT:
            return .red
        case .UNKNOWN:
            return .gray
        }
    }

    private var dateText: String {
        if !sale.saleDateDisplay.isEmpty {
            return sale.saleDateDisplay
        }

        let date = Date(
            timeIntervalSince1970: Double(sale.saleDateMillis) / 1000
        )
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "dd / MMMM / yyyy"
        return formatter.string(from: date)
    }
}
