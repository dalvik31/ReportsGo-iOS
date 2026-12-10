import SwiftUI

struct ClientsScreen: View {
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @Environment(\.openURL) private var openURL
    @State private var showingAddClient = false
    @State private var showingProfile: Bool = false
    @State private var clientToEdit: Client?
    @State private var clientToDelete: Client?
    @State private var clientForPayment: Client?
    @State private var errorMessage: String?
    @State private var searchText = ""

    private var filteredClients: [Client] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return clientsViewModel.clients }

        return clientsViewModel.clients.filter {
            $0.clientFullName.folding(
                options: [.diacriticInsensitive, .caseInsensitive],
                locale: .current
            ).contains(
                query.folding(
                    options: [.diacriticInsensitive, .caseInsensitive],
                    locale: .current
                )
            )
        }
    }

    private var showsGenericClient: Bool {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }

        return Client.genericName.folding(
            options: [.diacriticInsensitive, .caseInsensitive],
            locale: .current
        ).contains(
            query.folding(
                options: [.diacriticInsensitive, .caseInsensitive],
                locale: .current
            )
        )
    }

    var body: some View {
        VStack(spacing: 8) {
            NavigationView {
                List {
                    if showsGenericClient {
                        genericClientRow
                    }

                    ForEach(filteredClients) { client in
                        clientRow(client)
                    }

                    if filteredClients.isEmpty && !showsGenericClient {
                        Text("Sin resultados para \"\(searchText)\"")
                            .foregroundColor(.secondary)
                    }
                }
                .searchable(text: $searchText, prompt: "Buscar cliente")
                .navigationTitle("Clientes")
                .navigationBarItems(
                    trailing: HStack(spacing: 24) {
                        Button {
                            showingProfile = true
                        } label: {
                            Image(systemName: "person.crop.circle")
                        }

                        Button {
                            showingAddClient = true
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                )
                .onAppear {
                    getClients()
                }
                .sheet(isPresented: $showingAddClient, onDismiss: getClients) {
                    ClientFormScreen()
                        .environmentObject(clientsViewModel)
                }
                .sheet(item: $clientToEdit, onDismiss: getClients) { client in
                    ClientFormScreen(clientToEdit: client)
                        .environmentObject(clientsViewModel)
                }
                .sheet(item: $clientForPayment, onDismiss: getClients) { client in
                    ClientPaymentScreen(client: client)
                        .environmentObject(clientsViewModel)
                }
                .sheet(isPresented: $showingProfile) {
                    ProfileScreen()
                }
                .confirmationDialog(
                    "¿Realmente deseas eliminar el cliente?",
                    isPresented: Binding(
                        get: { clientToDelete != nil },
                        set: { if !$0 { clientToDelete = nil } }
                    ),
                    titleVisibility: .visible
                ) {
                    Button("Eliminar", role: .destructive) {
                        if let clientToDelete {
                            deleteClient(clientToDelete)
                        }
                        clientToDelete = nil
                    }
                    Button("Cancelar", role: .cancel) {
                        clientToDelete = nil
                    }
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
                    if clientsViewModel.isLoading {
                        LoadingView()
                    }
                }
            }
        }
    }

    private var genericClientRow: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.primary)
                    .frame(width: 50, height: 50)

                Image(systemName: "person.3.fill")
                    .foregroundColor(.PrimaryWhite)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(
                        Client.genericName
                    )
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)

                }
            }

            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture {
            clientForPayment = .generic
        }
    }

    private func clientRow(_ client: Client) -> some View {
        HStack(spacing: 12) {
            HStack(spacing: 12) {
                AvatarView(
                    initials: client.clientFullName.initials,
                    size: 50
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(client.clientFullName)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(Color.PrimaryBlack)

                    Text(
                        "Deuda: \(client.debt ?? 0, format: .currency(code: "MXN"))"
                    )
                    .font(.subheadline)
                    .foregroundColor(
                        client.getClientCreditLimitRiskColor()
                    )
                }

                Spacer()
            }
            .contentShape(Rectangle())
            .onTapGesture {
                clientForPayment = client
            }

            if !client.clientPhoneNumber.isEmpty {
                Button {
                    call(client.clientPhoneNumber)
                } label: {
                    Image(systemName: "phone")
                }
                .buttonStyle(
                    PrimaryIconButton(
                        systemName: "phone",
                        isSecondaryButton: true,
                        iconColor: .primary
                    )
                )
                .frame(width: 50, height: 50)
            }
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                clientToDelete = client
            } label: {
                Label("Eliminar", systemImage: "trash")
            }

            Button {
                clientToEdit = client
            } label: {
                Label("Editar", systemImage: "pencil")
            }
            .tint(.blue)
        }
    }

    private func deleteClient(_ client: Client) {
        Task {
            do {
                try await clientsViewModel.deleteClient(client)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func getClients() {
        Task {
            await clientsViewModel.getClients()
        }
    }

    private func call(_ phoneNumber: String) {
        let cleanPhoneNumber = phoneNumber.filter {
            $0.isNumber || $0 == "+"
        }

        guard let url = URL(string: "tel://\(cleanPhoneNumber)") else { return }
        openURL(url)
    }
}
