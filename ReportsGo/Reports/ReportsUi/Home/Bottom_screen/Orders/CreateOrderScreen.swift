import SwiftUI

struct CreateOrderScreen: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var ordersMainViewModel: OrdersMainViewModel
    @EnvironmentObject var clientsViewModel: ClientsViewModel

    let mainOrder: OrderMain
    let orderToEdit: Order?

    @State private var name: String
    @State private var orderDescription: String
    @State private var size: String
    @State private var isSizeNumeric: Bool
    @State private var color: String
    @State private var colorCode: String
    @State private var gender: String
    @State private var buy: Bool
    @State private var selectedClientId: String
    @State private var isSaving = false
    @State private var showingDeleteConfirmation = false
    @State private var errorMessage: String?

    private let sizes = [
        "SSS", "Extra chico", "Chico", "Mediano", "Grande",
        "Extra grande", "XXL"
    ]
    private let numericSizes = [
        "2", "4", "6", "8", "10", "12", "14", "16", "28", "30",
        "32", "34", "36", "38", "40", "42", "44", "46"
    ]
    private let genders = [
        "Caballero", "Dama", "Niño", "Niña", "Abuelo", "Abuela"
    ]
    private let colorNames = [
        "Negro", "Gris", "Blanco", "Rojo", "Naranja", "Amarillo",
        "Verde", "Azul", "Morado", "Fiusha", "Rosa"
    ]
    private let colorCodes = [
        "#090000", "#929292", "#FFFFFF", "#FF0000", "#FF6D00",
        "#FFD600", "#00C853", "#2962FF", "#6200EA", "#AA00FF",
        "#E95AFF"
    ]

    init(mainOrder: OrderMain, orderToEdit: Order? = nil) {
        self.mainOrder = mainOrder
        self.orderToEdit = orderToEdit
        _name = State(initialValue: orderToEdit?.orderName ?? "")
        _orderDescription = State(initialValue: orderToEdit?.orderDescription ?? "")
        _size = State(initialValue: orderToEdit?.orderSize ?? "")
        _isSizeNumeric = State(initialValue: orderToEdit?.orderSizeNumeric ?? false)
        _color = State(initialValue: orderToEdit?.orderColor ?? "")
        _colorCode = State(initialValue: orderToEdit?.orderColorCode ?? "")
        _gender = State(initialValue: orderToEdit?.orderGender ?? "")
        _buy = State(initialValue: orderToEdit?.orderBuy ?? false)
        _selectedClientId = State(initialValue: orderToEdit?.orderClientId ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Cliente") {
                    Picker("Cliente", selection: $selectedClientId) {
                        Text("Sin cliente").tag("")

                        if !selectedClientId.isEmpty,
                           !clientsViewModel.clients.contains(where: {
                               $0.id == selectedClientId
                           }) {
                            Text(orderToEdit?.orderClientName ?? "Cliente")
                                .tag(selectedClientId)
                        }

                        ForEach(clientsViewModel.clients) { client in
                            Text(client.clientFullName)
                                .tag(client.id ?? "")
                        }
                    }
                }

                Section("Pedido") {
                    TextField("Nombre", text: $name)
                    TextField(
                        "Descripción",
                        text: $orderDescription,
                        axis: .vertical
                    )
                    .lineLimit(2...4)

                    Toggle("Talla numérica", isOn: $isSizeNumeric)
                        .onChange(of: isSizeNumeric) { _ in
                            size = ""
                        }

                    Picker("Talla", selection: $size) {
                        Text("Selecciona").tag("")
                        ForEach(sizeOptions, id: \.self) { option in
                            Text(option).tag(option)
                        }
                    }

                    HStack {
                        TextField("Color", text: $color)

                        Menu {
                            ForEach(
                                Array(zip(colorNames, colorCodes)),
                                id: \.0
                            ) { option in
                                Button {
                                    color = option.0
                                    colorCode = option.1
                                } label: {
                                    Label(option.0, systemImage: "circle.fill")
                                }
                            }
                        } label: {
                            Circle()
                                .fill(Color(orderHex: colorCode))
                                .overlay {
                                    Circle().stroke(Color.secondary.opacity(0.4))
                                }
                                .frame(width: 28, height: 28)
                        }
                    }

                    Picker("Género", selection: $gender) {
                        Text("Selecciona").tag("")
                        ForEach(genderOptions, id: \.self) { option in
                            Text(option).tag(option)
                        }
                    }

                    if orderToEdit != nil {
                        Toggle("Comprado", isOn: $buy)
                    }
                }

                if orderToEdit != nil {
                    Section {
                        Button("Eliminar pedido", role: .destructive) {
                            showingDeleteConfirmation = true
                        }
                        .disabled(isSaving)
                    }
                }
            }
            .navigationTitle(orderToEdit == nil ? "Nuevo pedido" : "Editar pedido")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                    .disabled(isSaving)
                }

                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button(orderToEdit == nil ? "Guardar" : "Actualizar") {
                            saveOrder()
                        }
                    }
                }
            }
            .onAppear {
                if clientsViewModel.clients.isEmpty {
                    Task {
                        await clientsViewModel.getClients()
                    }
                }
            }
            .confirmationDialog(
                "¿Realmente deseas eliminar el pedido?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Eliminar", role: .destructive) {
                    deleteOrder()
                }
                Button("Cancelar", role: .cancel) {}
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
        }
    }

    private var sizeOptions: [String] {
        options(isSizeNumeric ? numericSizes : sizes, including: size)
    }

    private var genderOptions: [String] {
        options(genders, including: gender)
    }

    private func options(_ values: [String], including current: String) -> [String] {
        if current.isEmpty || values.contains(current) {
            return values
        }
        return [current] + values
    }

    private func saveOrder() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDescription = orderDescription
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanColor = color.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanName.isEmpty,
              !cleanDescription.isEmpty,
              !size.isEmpty,
              !cleanColor.isEmpty,
              !gender.isEmpty
        else {
            errorMessage = "Completa nombre, descripción, talla, color y género."
            return
        }

        let selectedClient = clientsViewModel.clients.first {
            $0.id == selectedClientId
        }

        var order = orderToEdit ?? Order()
        order.orderId = orderToEdit?.orderId ?? UUID().uuidString
        order.orderListId = mainOrder.orderId ?? ""
        order.orderName = cleanName
        order.orderDescription = cleanDescription
        order.orderSize = size
        order.orderSizeNumeric = isSizeNumeric
        order.orderColor = cleanColor
        order.orderColorCode = colorCode
        order.orderGender = gender
        order.orderBuy = buy
        order.orderSeason = orderToEdit?.orderSeason ?? mainOrder.orderSeason
        order.orderClientId = selectedClientId
        order.orderClientName = selectedClient?.clientFullName
            ?? (selectedClientId.isEmpty ? "" : orderToEdit?.orderClientName ?? "")

        if orderToEdit == nil {
            order.dateMillis = Int64(Date().timeIntervalSince1970 * 1000)
        }

        isSaving = true

        Task {
            do {
                if orderToEdit == nil {
                    try await ordersMainViewModel.createOrder(order)
                } else {
                    try await ordersMainViewModel.updateOrder(order)
                }
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }

            isSaving = false
        }
    }

    private func deleteOrder() {
        guard let orderToEdit else { return }

        isSaving = true

        Task {
            do {
                try await ordersMainViewModel.deleteOrder(orderToEdit)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }

            isSaving = false
        }
    }
}

private extension Color {
    init(orderHex hex: String) {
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
