import SwiftUI

/// Pantalla de abono de un cliente. Para el genérico solo muestra su
/// historial y el total vendido, porque no es un cliente real.
struct ClientPaymentScreen: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var clientsViewModel: ClientsViewModel

    let client: Client

    @State private var currentDebt: Float
    @State private var amount = ""
    @State private var concept = ""
    @State private var history: [ClientHistoryItem] = []
    @State private var isLoadingHistory = false
    @State private var isSaving = false
    @State private var successMessage: String?
    @State private var errorMessage: String?

    init(client: Client) {
        self.client = client
        _currentDebt = State(initialValue: client.debt ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        if client.isGeneric {
                            ZStack {
                                Circle()
                                    .fill(Color.red)
                                    .frame(width: 50, height: 50)

                                Image(systemName: "person.3.fill")
                                    .foregroundColor(.white)
                            }
                        } else {
                            AvatarView(
                                initials: client.clientFullName.initials,
                                size: 50
                            )
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Text(client.clientFullName)
                                    .font(.headline)

                                if client.isGeneric {
                                    Text("General")
                                        .font(.caption2)
                                        .fontWeight(.bold)
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(Color.red)
                                        .clipShape(Capsule())
                                }
                            }

                            if client.isGeneric {
                                Text(
                                    "\(clientsViewModel.genericTotalSold, format: .currency(code: "MXN")) vendido"
                                )
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundColor(.green)
                            } else {
                                Text(
                                    "Deuda: \(currentDebt, format: .currency(code: "MXN"))"
                                )
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                if !client.isGeneric {
                    Section("Abono") {
                        TextField("Monto a abonar", text: $amount)
                            .keyboardType(.decimalPad)

                        TextField("Concepto", text: $concept)

                        Button {
                            registerAbono()
                        } label: {
                            if isSaving {
                                ProgressView()
                                    .frame(maxWidth: .infinity)
                            } else {
                                Text("Abonar")
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .disabled(isSaving)
                    }
                }

                Section("Historial") {
                    if isLoadingHistory {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                    } else if history.isEmpty {
                        Text("Sin movimientos")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(history) { item in
                            HStack(alignment: .top, spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title)
                                        .font(.subheadline)

                                    Text(
                                        "\(item.paymentTypeText) · \(dateText(for: item))"
                                    )
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                }

                                Spacer()

                                Text(
                                    "\(item.amount, format: .currency(code: "MXN"))"
                                )
                                .font(.headline)
                                .foregroundColor(item.isPayment ? .green : .primary)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
            .navigationTitle(client.isGeneric ? "Genérico" : "Abonar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") {
                        dismiss()
                    }
                    .disabled(isSaving)
                }
            }
            .onAppear {
                loadHistory()
            }
            .alert(
                "Abono realizado",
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
        }
    }

    private func loadHistory() {
        isLoadingHistory = true

        Task {
            history = await clientsViewModel.getClientHistory(client: client)
            isLoadingHistory = false
        }
    }

    private func registerAbono() {
        let cleanAmount = amount.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanConcept = concept.trimmingCharacters(in: .whitespacesAndNewlines)

        guard let amountValue = parseDouble(cleanAmount), amountValue > 0 else {
            errorMessage = "Debes ingresar un monto válido."
            return
        }

        isSaving = true

        Task {
            do {
                let newDebt = try await clientsViewModel.registerAbono(
                    client: client,
                    amount: amountValue,
                    concept: cleanConcept.isEmpty ? "Sin concepto" : cleanConcept
                )

                currentDebt = Float(newDebt)
                amount = ""
                concept = ""
                successMessage = "¡Abono realizado!"
                loadHistory()
            } catch {
                errorMessage = error.localizedDescription
            }

            isSaving = false
        }
    }

    private func parseDouble(_ value: String) -> Double? {
        Double(value.replacingOccurrences(of: ",", with: "."))
    }

    private func dateText(for item: ClientHistoryItem) -> String {
        if !item.saleDateDisplay.isEmpty {
            return item.saleDateDisplay
        }

        let date = Date(
            timeIntervalSince1970: TimeInterval(item.saleDateMillis) / 1000
        )
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "dd / MMMM / yyyy"
        return formatter.string(from: date)
    }
}
