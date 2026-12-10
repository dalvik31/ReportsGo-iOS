import SwiftUI

struct OrderScreen: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var ordersMainViewModel: OrdersMainViewModel
    @EnvironmentObject var clientsViewModel: ClientsViewModel

    let mainOrder: OrderMain
    let orderToEdit: Order?

    @State private var name: String
    @State private var orderDescription: String
    @State private var selectedSizes: [String]
    @State private var isSizeNumeric: Bool
    @State private var selectedColors: [SelectedColor]
    @State private var customColor = ""

    private struct SelectedColor: Identifiable, Hashable {
        let name: String
        let code: String

        var id: String { name }
    }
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
        _selectedSizes = State(
            initialValue: Self.parseList(orderToEdit?.orderSize)
        )
        _isSizeNumeric = State(initialValue: orderToEdit?.orderSizeNumeric ?? false)
        _selectedColors = State(
            initialValue: Self.parseColors(
                names: orderToEdit?.orderColor,
                codes: orderToEdit?.orderColorCode
            )
        )
        _gender = State(initialValue: orderToEdit?.orderGender ?? "")
        _buy = State(initialValue: orderToEdit?.orderBuy ?? false)
        _selectedClientId = State(initialValue: orderToEdit?.orderClientId ?? "")
    }

    private static func parseList(_ value: String?) -> [String] {
        (value ?? "")
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private static func parseColors(
        names: String?,
        codes: String?
    ) -> [SelectedColor] {
        let colorNames = parseList(names)
        let colorCodes = (codes ?? "")
            .split(separator: ",", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }

        return colorNames.enumerated().map { index, name in
            SelectedColor(
                name: name,
                code: index < colorCodes.count ? colorCodes[index] : ""
            )
        }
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
                    TextField("¿Qué pidieron?", text: $name)
                    TextField(
                        "Descripción",
                        text: $orderDescription,
                        axis: .vertical
                    )
                    .lineLimit(2...4)

                    Toggle("Talla numérica", isOn: $isSizeNumeric)
                        .onChange(of: isSizeNumeric) { _ in
                            selectedSizes = []
                        }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Tallas")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        LazyVGrid(
                            columns: [
                                GridItem(.adaptive(minimum: 90), spacing: 8)
                            ],
                            spacing: 8
                        ) {
                            ForEach(sizeOptions, id: \.self) { option in
                                pill(
                                    title: option,
                                    isSelected: selectedSizes.contains(option)
                                ) {
                                    toggleSize(option)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Colores")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        LazyVGrid(
                            columns: [
                                GridItem(.adaptive(minimum: 90), spacing: 8)
                            ],
                            spacing: 8
                        ) {
                            ForEach(colorOptions) { option in
                                pill(
                                    title: option.name,
                                    isSelected: selectedColors.contains { $0.name == option.name },
                                    colorCode: option.code
                                ) {
                                    toggleColor(option)
                                }
                            }
                        }

                        HStack {
                            TextField("Otro color", text: $customColor)

                            Button("Agregar") {
                                addCustomColor()
                            }
                            .disabled(
                                customColor
                                    .trimmingCharacters(
                                        in: .whitespacesAndNewlines
                                    )
                                    .isEmpty
                            )
                        }
                    }
                    .padding(.vertical, 4)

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
        let base = isSizeNumeric ? numericSizes : sizes
        return base + selectedSizes.filter { !base.contains($0) }
    }

    private var colorOptions: [SelectedColor] {
        let predefined = zip(colorNames, colorCodes).map {
            SelectedColor(name: $0.0, code: $0.1)
        }
        return predefined + selectedColors.filter { selected in
            !predefined.contains { $0.name == selected.name }
        }
    }

    private func pill(
        title: String,
        isSelected: Bool,
        colorCode: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let colorCode {
                    Circle()
                        .fill(Color(orderHex: colorCode))
                        .overlay {
                            Circle()
                                .stroke(Color.secondary.opacity(0.4))
                        }
                        .frame(width: 14, height: 14)
                }

                Text(title)
                    .font(.subheadline)
                    .lineLimit(1)

                if isSelected {
                    Image(systemName: "xmark")
                        .font(.caption2)
                        .fontWeight(.bold)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .foregroundColor(isSelected ? .white : .primary)
            .background(
                isSelected ? Color.accentColor : Color.secondary.opacity(0.15)
            )
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func toggleSize(_ size: String) {
        if let index = selectedSizes.firstIndex(of: size) {
            selectedSizes.remove(at: index)
        } else {
            selectedSizes.append(size)
        }
    }

    private func toggleColor(_ color: SelectedColor) {
        if let index = selectedColors.firstIndex(where: {
            $0.name == color.name
        }) {
            selectedColors.remove(at: index)
        } else {
            selectedColors.append(color)
        }
    }

    private func addCustomColor() {
        let name = customColor.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !name.isEmpty else { return }

        let color = SelectedColor(name: name, code: "")
        if !selectedColors.contains(where: { $0.name == color.name }) {
            selectedColors.append(color)
        }
        customColor = ""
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
        guard !cleanName.isEmpty,
              !cleanDescription.isEmpty,
              !selectedSizes.isEmpty,
              !selectedColors.isEmpty,
              !gender.isEmpty
        else {
            errorMessage = "Completa nombre, descripción, al menos una talla, un color y género."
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
        order.orderSize = selectedSizes.joined(separator: ", ")
        order.orderSizeNumeric = isSizeNumeric
        order.orderColor = selectedColors
            .map(\.name)
            .joined(separator: ", ")
        order.orderColorCode = selectedColors
            .map(\.code)
            .joined(separator: ", ")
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
