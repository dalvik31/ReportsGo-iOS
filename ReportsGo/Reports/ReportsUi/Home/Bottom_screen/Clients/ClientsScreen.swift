import SwiftUI

struct ClientsScreen: View {
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @Environment(\.openURL) private var openURL
    @State private var showingAddClient = false
    @State private var showingProfile: Bool = false
    @State private var clientToEdit: Client?
    @State private var clientForPayment: Client?

    var body: some View {
        VStack(spacing: 8) {
            NavigationView {
                List {
                    genericClientRow

                    ForEach(clientsViewModel.clients) { client in
                        clientRow(client)
                    }
                }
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
                    .fill(Color.red)
                    .frame(width: 50, height: 50)

                Image(systemName: "person.3.fill")
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(Client.genericId)
                        .font(.subheadline)
                        .foregroundColor(Color.PrimaryBlack)

                    Text("General")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.red)
                        .clipShape(Capsule())
                }

                Text(
                    "\(clientsViewModel.genericTotalSold, format: .currency(code: "MXN"))"
                )
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(.green)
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
                        .font(.subheadline)
                        .foregroundColor(Color.PrimaryBlack)

                    Text(
                        "\(client.debt ?? 0, format: .currency(code: "MXN"))"
                    )
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(
                        client.getClientCreditLimitRiskColor()
                    )
                }

                Spacer()
            }
            .contentShape(Rectangle())
            .gesture(
                LongPressGesture(minimumDuration: 0.45)
                    .onEnded { _ in
                        clientToEdit = client
                    }
                    .exclusively(
                        before: TapGesture()
                            .onEnded {
                                clientForPayment = client
                            }
                    )
            )

            if !client.clientPhoneNumber.isEmpty {
                Button {
                    call(client.clientPhoneNumber)
                } label: {
                    Image(systemName: "phone")
                }
                .buttonStyle(
                    PrimaryIconButton(
                        systemName: "phone",
                        isSecondaryButton: true
                    )
                )
                .frame(width: 50, height: 50)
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
