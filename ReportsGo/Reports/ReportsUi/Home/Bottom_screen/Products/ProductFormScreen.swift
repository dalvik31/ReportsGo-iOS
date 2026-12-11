import PhotosUI
import SwiftUI
import UIKit

struct ProductFormScreen: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var productsViewModel: ProductsViewModel

    let productToEdit: Product?

    @State private var name: String
    @State private var productDescription: String
    @State private var buyPrice: String
    @State private var sellPrice: String
    @State private var size: String
    @State private var isSizeNumeric: Bool
    @State private var color: String
    @State private var colorCode: String
    @State private var gender: String
    @State private var stock: String
    @State private var code: String
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var showingPhotoPicker = false
    @State private var showingScanner = false
    @State private var imageData: Data?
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

    init(productToEdit: Product? = nil) {
        self.productToEdit = productToEdit
        _name = State(initialValue: productToEdit?.productName ?? "")
        _productDescription = State(initialValue: productToEdit?.productDescription ?? "")
        _buyPrice = State(initialValue: Self.priceText(productToEdit?.productPriceBuy))
        _sellPrice = State(initialValue: Self.priceText(productToEdit?.productPriceSale))

        let currentSize = productToEdit?.talla?.isEmpty == false
            ? (productToEdit?.talla ?? "")
            : (productToEdit?.productSize ?? "")
        _size = State(initialValue: currentSize)
        _isSizeNumeric = State(initialValue: productToEdit?.productSizeNumeric ?? false)

        let currentColor = productToEdit?.productColor?.isEmpty == false
            ? (productToEdit?.productColor ?? "")
            : (productToEdit?.color ?? "")
        _color = State(initialValue: currentColor)
        _colorCode = State(initialValue: productToEdit?.productColorCode ?? "")
        _gender = State(initialValue: productToEdit?.productType ?? "")
        _stock = State(initialValue: productToEdit.map { String($0.inStock ?? 0) } ?? "")
        _code = State(initialValue: productToEdit?.productCode ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    productImage

                    Button {
                        showingPhotoPicker = true
                    } label: {
                        Label(
                            productToEdit == nil && imageData == nil
                                ? "Seleccionar foto"
                                : "Cambiar foto",
                            systemImage: "photo"
                        )
                    }
                    .buttonStyle(PrimaryButton())
                    .listRowInsets(
                        EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16)
                    )
                    .photosPicker(
                        isPresented: $showingPhotoPicker,
                        selection: $selectedPhoto,
                        matching: .images
                    )
                }

                Section("Producto") {
                    TextField("Nombre", text: $name)
                    TextField("Descripción", text: $productDescription, axis: .vertical)
                        .lineLimit(2...4)

                    HStack {
                        TextField("Precio de compra", text: $buyPrice)
                            .keyboardType(.decimalPad)
                        TextField("Precio de venta", text: $sellPrice)
                            .keyboardType(.decimalPad)
                    }
                }

                Section("Detalles") {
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
                            ForEach(Array(zip(colorNames, colorCodes)), id: \.0) { option in
                                Button {
                                    color = option.0
                                    colorCode = option.1
                                } label: {
                                    Label(option.0, systemImage: "circle.fill")
                                }
                            }
                        } label: {
                            Circle()
                                .fill(Color(hex: colorCode))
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

                    TextField("Inventario", text: $stock)
                        .keyboardType(.numberPad)

                    HStack {
                        TextField("Código", text: $code)

                        Button {
                            showingScanner = true
                        } label: {
                            Image(systemName: "barcode.viewfinder")
                                .font(.title2)
                        }
                        .buttonStyle(.borderless)
                        .disabled(!BarcodeScannerView.isAvailable)
                    }
                }

                if productToEdit != nil {
                        Button("Eliminar producto") {
                            showingDeleteConfirmation = true
                        }
                        .buttonStyle(PrimaryButton())
                        .listRowBackground(Color.clear)

                        .disabled(isSaving)
                }
            }
            .sheet(isPresented: $showingScanner) {
                BarcodeScannerView { scannedCode in
                    code = scannedCode
                }
                .ignoresSafeArea()
            }
            .navigationTitle(productToEdit == nil ? "Nuevo producto" : "Editar producto")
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
                        Button(productToEdit == nil ? "Guardar" : "Actualizar") {
                            saveProduct()
                        }
                    }
                }
            }
            .onChange(of: selectedPhoto) { newValue in
                loadSelectedPhoto(newValue)
            }
            .confirmationDialog(
                "¿Realmente deseas eliminar el producto?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Eliminar", role: .destructive) {
                    deleteProduct()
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

    @ViewBuilder
    private var productImage: some View {
        if let imageData, let uiImage = UIImage(data: imageData) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity)
                .frame(height: 220)
                .clipped()
                .cornerRadius(12)
        } else if let urlImage = productToEdit?.urlImage,
                  !urlImage.isEmpty,
                  let url = URL(string: urlImage) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                case .failure:
                    placeholderImage
                default:
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 220)
            .clipped()
            .cornerRadius(12)
        } else {
            placeholderImage
                .frame(maxWidth: .infinity)
                .frame(height: 220)
                .background(Color.secondary.opacity(0.1))
                .cornerRadius(12)
        }
    }

    private var placeholderImage: some View {
        Image(systemName: "photo")
            .font(.system(size: 48))
            .foregroundColor(.secondary)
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

    private func loadSelectedPhoto(_ item: PhotosPickerItem?) {
        guard let item else { return }

        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data),
                      let jpegData = image.jpegData(compressionQuality: 0.8) else {
                    errorMessage = "No se pudo cargar la foto seleccionada."
                    return
                }

                imageData = jpegData
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func saveProduct() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDescription = productDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanColor = color.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCode = code.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanName.isEmpty,
              !cleanDescription.isEmpty,
              !size.isEmpty,
              !cleanColor.isEmpty,
              !gender.isEmpty,
              !cleanCode.isEmpty,
              let buyPriceValue = parseDouble(buyPrice),
              let sellPriceValue = parseDouble(sellPrice),
              let stockValue = Int(stock.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            errorMessage = "Completa todos los campos con valores válidos."
            return
        }

        if productToEdit == nil && imageData == nil {
            errorMessage = "Selecciona una foto del producto."
            return
        }

        let millis = Int64(Date().timeIntervalSince1970 * 1000)
        let product = Product(
            productDate: String(millis),
            productId: productToEdit?.productId ?? UUID().uuidString,
            urlImage: productToEdit?.urlImage ?? "",
            productName: cleanName.lowercased(),
            productDescription: cleanDescription,
            productType: gender,
            productPriceBuy: buyPriceValue,
            productPriceSale: sellPriceValue,
            productCode: cleanCode,
            productSize: size,
            productSizeNumeric: isSizeNumeric,
            productColor: cleanColor,
            productColorCode: colorCode,
            inStock: stockValue,
            talla: size,
            color: cleanColor
        )

        isSaving = true

        Task {
            do {
                if productToEdit == nil {
                    guard let imageData else { return }
                    try await productsViewModel.createProduct(product, imageData: imageData)
                } else {
                    try await productsViewModel.updateProduct(product, imageData: imageData)
                }

                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }

            isSaving = false
        }
    }

    private func deleteProduct() {
        guard let productToEdit else { return }

        isSaving = true

        Task {
            do {
                try await productsViewModel.deleteProduct(productToEdit)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }

            isSaving = false
        }
    }

    private func parseDouble(_ value: String) -> Double? {
        Double(
            value
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: ",", with: ".")
        )
    }

    private static func priceText(_ value: Double?) -> String {
        guard let value else { return "" }
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(Int(value))
        }
        return String(value)
    }
}

private extension Color {
    init(hex: String) {
        let cleanHex = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")

        var value: UInt64 = 0
        Scanner(string: cleanHex).scanHexInt64(&value)

        if cleanHex.count == 6 {
            self.init(
                red: Double((value >> 16) & 0xFF) / 255,
                green: Double((value >> 8) & 0xFF) / 255,
                blue: Double(value & 0xFF) / 255
            )
        } else {
            self = .secondary
        }
    }
}
