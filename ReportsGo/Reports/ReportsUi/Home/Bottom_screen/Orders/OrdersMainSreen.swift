import SwiftUI

struct OrdersMainSreen: View {
    @EnvironmentObject var ordersMainViewModel: OrdersMainViewModel

    @State private var selectedStatus: OrderStatus = .IN_PROGRESS
    @State private var showingAddOrder = false
    @State private var showingProfile = false
    @State private var mainOrderToDelete: OrderMain?
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationView {
            VStack {
                Picker("Estado", selection: $selectedStatus) {
                    Text("En progreso (\(count(for: .IN_PROGRESS)))")
                        .tag(OrderStatus.IN_PROGRESS)
                    Text("Hechas (\(count(for: .DONE)))")
                        .tag(OrderStatus.DONE)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 8)

                List {
                    ForEach(filteredOrders) { orderMain in
                        ZStack {
                            OrderMainItem(orderMain: orderMain)

                            NavigationLink(
                                destination: OrdersDetailListScreen(
                                    mainOrder: orderMain
                                )
                            ) {
                                EmptyView()
                            }
                            .opacity(0)
                        }
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(
                            EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8)
                        )
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                mainOrderToDelete = orderMain
                            } label: {
                                Label("Eliminar", systemImage: "trash")
                            }

                            Button {
                                updateStatus(orderMain)
                            } label: {
                                Label(
                                    orderMain.orderStatus == .DONE
                                        ? "En progreso"
                                        : "Hecha",
                                    systemImage: orderMain.orderStatus == .DONE
                                        ? "arrow.uturn.backward"
                                        : "checkmark"
                                )
                            }
                            .tint(.green)
                        }
                    }
                }
                .overlay {
                    if filteredOrders.isEmpty {
                        VStack(spacing: 16) {
                            Image("ic_vector_empty_main_orders")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 220)

                            Text("No tienes listas de pedidos")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                    }
                }

                if let errorMessage = ordersMainViewModel.errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .padding(.bottom, 12)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.clear)
            .navigationViewStyle(.stack)
            .navigationTitle("Pedidos")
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
                        showingAddOrder = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .onAppear {
                getOrdersMain()
            }
            .sheet(isPresented: $showingAddOrder) {
                NavigationStack {
                    VStack(spacing: 20) {
                        Spacer()

                        Image(systemName: seasonIcon)
                            .font(.system(size: 64))
                            .foregroundColor(seasonColor)

                        VStack(spacing: 8) {
                            Text("Temporada")
                                .font(.title2)
                                .fontWeight(.bold)

                            HStack(spacing: 8) {
                                Circle()
                                    .fill(seasonColor)
                                    .frame(width: 10, height: 10)

                                Text(seasonName)
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                            }

                            Text(ordersMainViewModel.suggestedMainOrderName())
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.top, 8)
                        }

                        Spacer()

                        Button {
                            createList()
                        } label: {
                            if isSaving {
                                ProgressView()
                                    .frame(maxWidth: .infinity)
                            } else {
                                Text("Crear lista")
                                    .fontWeight(.bold)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(isSaving)
                    }
                    .padding(24)
                    .navigationTitle("Nueva lista")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancelar") {
                                showingAddOrder = false
                            }
                            .disabled(isSaving)
                        }
                    }
                }
                .presentationDetents([.medium])
            }
            .sheet(isPresented: $showingProfile) {
                ProfileScreen()
            }
            .confirmationDialog(
                "¿Realmente deseas eliminar esta lista y sus pedidos?",
                isPresented: Binding(
                    get: { mainOrderToDelete != nil },
                    set: { if !$0 { mainOrderToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Eliminar", role: .destructive) {
                    if let mainOrderToDelete {
                        delete(mainOrderToDelete)
                    }
                    mainOrderToDelete = nil
                }
                Button("Cancelar", role: .cancel) {
                    mainOrderToDelete = nil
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
                if ordersMainViewModel.isLoading {
                    LoadingView()
                }
            }
        }
    }

    private var seasonName: String {
        ordersMainViewModel.currentSeason() == .SPRING
            ? "Primavera - Verano"
            : "Otoño - Invierno"
    }

    private var seasonIcon: String {
        ordersMainViewModel.currentSeason() == .SPRING ? "leaf" : "leaf.fill"
    }

    private var seasonColor: Color {
        ordersMainViewModel.currentSeason() == .SPRING ? .green : .orange
    }

    private var filteredOrders: [OrderMain] {
        ordersMainViewModel.ordersMain.filter {
            $0.orderStatus == selectedStatus
        }
    }

    private func count(for status: OrderStatus) -> Int {
        ordersMainViewModel.ordersMain.filter {
            $0.orderStatus == status
        }.count
    }

    private func getOrdersMain() {
        Task {
            await ordersMainViewModel.getOrdersMain()
        }
    }

    private func createList() {
        isSaving = true

        Task {
            do {
                try await ordersMainViewModel.createMainOrder()
                selectedStatus = .IN_PROGRESS
                showingAddOrder = false
            } catch {
                errorMessage = error.localizedDescription
            }

            isSaving = false
        }
    }

    private func updateStatus(_ mainOrder: OrderMain) {
        Task {
            do {
                try await ordersMainViewModel.updateStatusMainOrder(mainOrder)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func delete(_ mainOrder: OrderMain) {
        Task {
            do {
                try await ordersMainViewModel.deleteMainOrder(mainOrder)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
