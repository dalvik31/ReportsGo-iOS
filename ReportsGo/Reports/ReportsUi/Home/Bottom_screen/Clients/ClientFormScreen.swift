import SwiftUI

struct ClientFormScreen: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var clientsViewModel: ClientsViewModel

    let clientToEdit: Client?

    @State private var name: String
    @State private var lastName: String
    @State private var detail: String
    @State private var phone: String
    @State private var creditLimit: String
    @State private var isSaving = false
    @State private var showingDeleteConfirmation = false
    @State private var errorMessage: String?

    init(clientToEdit: Client? = nil) {
        self.clientToEdit = clientToEdit
        _name = State(initialValue: clientToEdit?.name ?? "")
        _lastName = State(initialValue: clientToEdit?.lastNanme ?? "")
        _detail = State(initialValue: clientToEdit?.detail ?? "")
        _phone = State(initialValue: clientToEdit?.phone ?? "")
        _creditLimit = State(initialValue: Self.creditText(clientToEdit?.limit))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Cliente") {
                    TextField("Nombre(s)", text: $name)
                    TextField("Apellidos", text: $lastName)
                    TextField("Información", text: $detail, axis: .vertical)
                        .lineLimit(2...4)
                    TextField("Teléfono", text: $phone)
                        .keyboardType(.phonePad)
                }

                Section("Crédito") {
                    TextField("Límite de crédito", text: $creditLimit)
                        .keyboardType(.decimalPad)

                    if clientToEdit != nil {
                        HStack {
                            Text("Deuda actual")
                            Spacer()
                            Text(
                                "\(clientToEdit?.debt ?? 0, format: .currency(code: "MXN"))"
                            )
                            .foregroundColor(.secondary)
                        }
                    }
                }

                if clientToEdit != nil {
                    Section {
                        Button("Eliminar cliente", role: .destructive) {
                            showingDeleteConfirmation = true
                        }
                        .disabled(isSaving)
                    }
                }
            }
            .navigationTitle(clientToEdit == nil ? "Nuevo cliente" : "Editar cliente")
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
                        Button(clientToEdit == nil ? "Guardar" : "Actualizar") {
                            saveClient()
                        }
                    }
                }
            }
            .confirmationDialog(
                "¿Realmente deseas eliminar el cliente?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Eliminar", role: .destructive) {
                    deleteClient()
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

    private func saveClient() {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanLastName = lastName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDetail = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCreditLimit = creditLimit.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanName.isEmpty else {
            errorMessage = "Escribe el nombre del cliente."
            return
        }

        let creditLimitValue: Float
        if cleanCreditLimit.isEmpty {
            // Igual que Android: sin límite escrito queda en $1,500.
            creditLimitValue = 1500
        } else if let parsedLimit = parseFloat(cleanCreditLimit), parsedLimit >= 0 {
            creditLimitValue = parsedLimit
        } else {
            errorMessage = "Escribe un límite de crédito válido."
            return
        }

        let millis = Int64(Date().timeIntervalSince1970 * 1000)
        let client = Client(
            id: clientToEdit?.id ?? UUID().uuidString,
            dateClient: clientToEdit?.dateClient ?? String(millis),
            debt: clientToEdit?.debt ?? 0,
            detail: cleanDetail,
            lastNanme: cleanLastName,
            limit: creditLimitValue,
            name: cleanName,
            phone: cleanPhone
        )

        isSaving = true

        Task {
            do {
                if clientToEdit == nil {
                    try await clientsViewModel.createClient(client)
                } else {
                    try await clientsViewModel.updateClient(client)
                }

                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }

            isSaving = false
        }
    }

    private func deleteClient() {
        guard let clientToEdit else { return }

        isSaving = true

        Task {
            do {
                try await clientsViewModel.deleteClient(clientToEdit)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }

            isSaving = false
        }
    }

    private func parseFloat(_ value: String) -> Float? {
        Float(value.replacingOccurrences(of: ",", with: "."))
    }

    private static func creditText(_ value: Float?) -> String {
        guard let value else { return "" }
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(Int(value))
        }
        return String(value)
    }
}
