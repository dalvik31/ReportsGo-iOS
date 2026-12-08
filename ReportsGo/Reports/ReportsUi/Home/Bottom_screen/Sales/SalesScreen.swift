import SwiftUI

struct SalesScreen: View {
    @EnvironmentObject var salesViewModel: SalesViewModel
    @EnvironmentObject var productsViewModel: ProductsViewModel
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var financesViewModel: FinancesViewModel

    @State private var showingFinances = false
    @State private var showingProfile = false
    @State private var showingClientPicker = false
    @State private var showingProductPicker = false
    @State private var showingPaymentType = false
    @State private var showingNoClient = false
    @State private var showingCreditExceeded = false
    @State private var itemToRemove: SaleCartItem?
    @State private var successMessage: String?
    @State private var errorMessage: String?

    var body: some View {
        NavigationView {
            VStack(spacing: 12) {
                clientRow

                Button {
                    showingProductPicker = true
                } label: {
                    Label("Seleccionar producto", systemImage: "cart.badge.plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .padding(.horizontal)

                if salesViewModel.cartItems.isEmpty {
                    Spacer()
                    Image(systemName: "cart")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("Agrega productos para generar la venta")
                        .foregroundColor(.secondary)
                    Spacer()
                } else {
                    List {
                        Section("Carrito") {
                            ForEach(salesViewModel.cartItems) { item in
                                cartRow(item)
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) {
                                            salesViewModel.removeProduct(item)
                                        } label: {
                                            Label("Eliminar", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                    .listStyle(.plain)

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Total a pagar")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(
                                salesViewModel.totalSale,
                                format: .currency(code: "MXN")
                            )
                            .font(.title3)
                            .fontWeight(.bold)
                        }

                        Spacer()

                        Button("Pagar") {
                            startPayment()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(salesViewModel.isSaving)
                    }
                    .padding()
                    .background(Color.secondary.opacity(0.12))
                }
            }
            .navigationTitle("Generar venta")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.crop.circle")
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingFinances = true
                    } label: {
                        Image(systemName: "chart.bar")
                    }
                }
            }
            .sheet(isPresented: $showingFinances) {
                FinancesScreen()
                    .environmentObject(financesViewModel)
            }
            .sheet(isPresented: $showingProfile) {
                ProfileScreen()
            }
            .sheet(isPresented: $showingClientPicker) {
                ClientPickerView(
                    clients: clientsViewModel.clients,
                    onSelect: { client in
                        salesViewModel.selectedClient = client
                        showingClientPicker = false
                    }
                )
            }
            .sheet(isPresented: $showingProductPicker) {
                ProductPickerView(
                    products: productsViewModel.products,
                    quantity: { product in
                        salesViewModel.quantity(for: product)
                    },
                    onSelect: { product in
                        salesViewModel.addProduct(product)
                    }
                )
            }
            .confirmationDialog(
                "Tipo de transacción",
                isPresented: $showingPaymentType,
                titleVisibility: .visible
            ) {
                Button("Crédito") {
                    startCreditSale()
                }
                Button("Contado") {
                    saveSale(isCreditSale: false)
                }
                Button("Cancelar", role: .cancel) {}
            }
            .confirmationDialog(
                "No seleccionaste un cliente",
                isPresented: $showingNoClient,
                titleVisibility: .visible
            ) {
                Button("Continuar de contado") {
                    saveSale(isCreditSale: false)
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("La venta quedará registrada en el cliente Genérico.")
            }
            .confirmationDialog(
                "La venta excede el crédito",
                isPresented: $showingCreditExceeded,
                titleVisibility: .visible
            ) {
                Button("Continuar") {
                    saveSale(isCreditSale: true)
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text(creditExceededMessage)
            }
            .confirmationDialog(
                "¿Quitar este producto del carrito?",
                isPresented: Binding(
                    get: { itemToRemove != nil },
                    set: { if !$0 { itemToRemove = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Quitar", role: .destructive) {
                    if let itemToRemove {
                        salesViewModel.removeProduct(itemToRemove)
                    }
                    itemToRemove = nil
                }
                Button("Cancelar", role: .cancel) {
                    itemToRemove = nil
                }
            }
            .alert(
                "Venta registrada",
                isPresented: Binding(
                    get: { successMessage != nil },
                    set: { if !$0 { successMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(successMessage ?? "")
            }
            .alert(
                "Error",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .overlay {
                if salesViewModel.isSaving {
                    LoadingView()
                }
            }
            .onAppear {
                Task {
                    await productsViewModel.getProducts()
                    await clientsViewModel.getClients()
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    @ViewBuilder
    private var clientRow: some View {
        if let client = salesViewModel.selectedClient {
            HStack(spacing: 12) {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 34))
                    .foregroundColor(.secondary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(client.clientFullName)
                        .font(.headline)
                    Text(
                        "Deuda \(money(Double(client.debt ?? 0))) · Límite \(money(Double(client.limit ?? 0)))"
                    )
                    .font(.caption)
                    .foregroundColor(.secondary)
                }

                Spacer()

                Button {
                    showingClientPicker = true
                } label: {
                    Text("Cambiar")
                        .font(.subheadline)
                }

                Button {
                    salesViewModel.selectedClient = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color.secondary.opacity(0.12))
            .cornerRadius(12)
            .padding(.horizontal)
            .padding(.top, 8)
        } else {
            Button {
                showingClientPicker = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.system(size: 30))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Buscar cliente")
                            .font(.headline)
                        Text("Cliente no seleccionado")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color.secondary.opacity(0.12))
                .cornerRadius(12)
            }
            .buttonStyle(.plain)
            .padding(.horizontal)
            .padding(.top, 8)
        }
    }

    private func cartRow(_ item: SaleCartItem) -> some View {
        HStack(spacing: 12) {
            productImage(item.product)
                .frame(width: 52, height: 52)
                .cornerRadius(10)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.product.productName ?? "")
                    .font(.headline)
                    .lineLimit(1)
                Text(
                    "\(money(item.product.productPriceSale ?? 0)) · Stock \(item.product.inStock ?? 0)"
                )
                .font(.caption)
                .foregroundColor(.secondary)

                HStack(spacing: 14) {
                    Button {
                        if item.quantity > 1 {
                            salesViewModel.decrementProduct(item)
                        } else {
                            itemToRemove = item
                        }
                    } label: {
                        Image(systemName: "minus.circle.fill")
                    }
                    .buttonStyle(.plain)

                    Text("\(item.quantity)")
                        .fontWeight(.bold)
                        .frame(minWidth: 24)

                    Button {
                        salesViewModel.incrementProduct(item)
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                    .buttonStyle(.plain)
                    .disabled(item.quantity >= (item.product.inStock ?? 0))
                }
            }

            Spacer()

            Text(item.total, format: .currency(code: "MXN"))
                .font(.headline)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func productImage(_ product: Product) -> some View {
        if let urlString = product.urlImage,
           !urlString.isEmpty,
           let url = URL(string: urlString) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                default:
                    productPlaceholder
                }
            }
            .clipped()
        } else {
            productPlaceholder
        }
    }

    private var productPlaceholder: some View {
        ZStack {
            Color.secondary.opacity(0.12)
            Image(systemName: "cart")
                .foregroundColor(.secondary)
        }
    }

    private var creditExceededMessage: String {
        guard let client = salesViewModel.selectedClient else {
            return ""
        }

        let limit = Double(client.limit ?? 0)
        let debt = Double(client.debt ?? 0)
        let newLimit = debt + salesViewModel.totalSale

        return "El límite actual es \(money(limit)) y subiría a \(money(newLimit))."
    }

    private func startPayment() {
        guard !salesViewModel.cartItems.isEmpty else { return }

        if salesViewModel.selectedClient == nil {
            showingNoClient = true
        } else {
            showingPaymentType = true
        }
    }

    private func startCreditSale() {
        guard let client = salesViewModel.selectedClient else {
            showingNoClient = true
            return
        }

        let available = Double(client.limit ?? 0) - Double(client.debt ?? 0)
        if salesViewModel.totalSale > available {
            showingCreditExceeded = true
        } else {
            saveSale(isCreditSale: true)
        }
    }

    private func saveSale(isCreditSale: Bool) {
        Task {
            do {
                let result = try await salesViewModel.saveSale(
                    isCreditSale: isCreditSale
                )

                await productsViewModel.getProducts()
                await clientsViewModel.getClients()
                await financesViewModel.loadFinances()

                if let newDebt = result.newDebt {
                    successMessage =
                        "Total \(money(result.total)). Nueva deuda: \(money(newDebt))."
                } else {
                    successMessage = "Total \(money(result.total))."
                }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func money(_ value: Double) -> String {
        value.formatted(.currency(code: "MXN"))
    }
}

private struct ClientPickerView: View {
    @Environment(\.dismiss) private var dismiss

    let clients: [Client]
    let onSelect: (Client?) -> Void

    @State private var searchText = ""

    var body: some View {
        NavigationStack {
            List {
                Button {
                    onSelect(nil)
                } label: {
                    Label("Sin cliente (Genérico)", systemImage: "person.2")
                }

                ForEach(filteredClients, id: \.id) { client in
                    Button {
                        onSelect(client)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(client.clientFullName)
                                .foregroundColor(.primary)
                            Text(
                                "Deuda \(money(Double(client.debt ?? 0))) · Límite \(money(Double(client.limit ?? 0)))"
                            )
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Seleccionar cliente")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Buscar cliente")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var filteredClients: [Client] {
        let query = searchText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        guard !query.isEmpty else { return clients }
        return clients.filter {
            $0.clientFullName.lowercased().contains(query)
        }
    }

    private func money(_ value: Double) -> String {
        value.formatted(.currency(code: "MXN"))
    }
}

private struct ProductPickerView: View {
    @Environment(\.dismiss) private var dismiss

    let products: [Product]
    let quantity: (Product) -> Int
    let onSelect: (Product) -> Void

    @State private var searchText = ""

    var body: some View {
        NavigationStack {
            List(filteredProducts) { product in
                Button {
                    onSelect(product)
                } label: {
                    HStack(spacing: 12) {
                        productImage(product)
                            .frame(width: 48, height: 48)
                            .cornerRadius(8)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(product.productName ?? "")
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            Text(
                                "\(money(product.productPriceSale ?? 0)) · Stock \(product.inStock ?? 0)"
                            )
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }

                        Spacer()

                        if quantity(product) > 0 {
                            Text("x\(quantity(product))")
                                .fontWeight(.bold)
                                .foregroundColor(.green)
                        }

                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(
                                (product.inStock ?? 0) > 0 ? .green : .gray
                            )
                    }
                }
                .disabled((product.inStock ?? 0) <= 0)
                .opacity((product.inStock ?? 0) > 0 ? 1 : 0.45)
            }
            .navigationTitle("Seleccionar producto")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Buscar producto")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var filteredProducts: [Product] {
        let query = searchText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        guard !query.isEmpty else { return products }
        return products.filter {
            ($0.productName ?? "").lowercased().contains(query)
                || ($0.productCode ?? "").lowercased().contains(query)
        }
    }

    @ViewBuilder
    private func productImage(_ product: Product) -> some View {
        if let urlString = product.urlImage,
           !urlString.isEmpty,
           let url = URL(string: urlString) {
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

    private func money(_ value: Double) -> String {
        value.formatted(.currency(code: "MXN"))
    }
}
