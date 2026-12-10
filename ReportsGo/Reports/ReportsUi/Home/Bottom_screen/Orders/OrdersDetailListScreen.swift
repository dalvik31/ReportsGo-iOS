import SwiftUI

struct OrdersDetailListScreen: View {
    @EnvironmentObject var ordersMainViewModel: OrdersMainViewModel
    @EnvironmentObject var clientsViewModel: ClientsViewModel

    let mainOrder: OrderMain

    @State private var showingAddOrder = false
    @State private var orderToEdit: Order?
    @State private var orderToDelete: Order?
    @State private var selectedOrderIds: Set<String> = []
    @State private var showingMoveOrders = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        VStack {
            HStack {
                ProgressView(
                    value: currentMainOrder.getOrderProgress(),
                    total: 100
                )

                Text("\(Int(currentMainOrder.getOrderProgress())) %")
                    .font(.subheadline)
                    .fontWeight(.bold)
            }
            .padding(.horizontal)
            .padding(.top, 8)

            if !selectedOrderIds.isEmpty {
                HStack {
                    Text("\(selectedOrderIds.count) seleccionados")
                        .font(.subheadline)

                    Spacer()

                    Button("Cancelar") {
                        selectedOrderIds.removeAll()
                    }

                    Button("Mover") {
                        showingMoveOrders = true
                    }
                    .fontWeight(.bold)
                }
                .padding(.horizontal)
                .padding(.top, 8)
            }

            List {
                ForEach(currentMainOrder.orderLists) { order in
                    OrderItem(
                        order: order,
                        isSelected: selectedOrderIds.contains(order.id)
                    )
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(
                        EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8)
                    )
                    .contentShape(Rectangle())
                    .gesture(
                        LongPressGesture(minimumDuration: 0.45)
                            .onEnded { _ in
                                toggleSelection(order)
                            }
                            .exclusively(
                                before: TapGesture()
                                    .onEnded {
                                        if selectedOrderIds.isEmpty {
                                            toggleBuy(order)
                                        } else {
                                            toggleSelection(order)
                                        }
                                    }
                            )
                    )
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            orderToDelete = order
                        } label: {
                            Label("Eliminar", systemImage: "trash")
                        }

                        Button {
                            orderToEdit = order
                        } label: {
                            Label("Editar", systemImage: "pencil")
                        }
                        .tint(.blue)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.clear)
            .overlay {
                if currentMainOrder.orderLists.isEmpty {
                    VStack(spacing: 16) {
                        Image("ic_vector_empty_orders")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 220)

                        Text("No tienes pedidos en esta lista")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                }
            }
        }
        .navigationTitle("\(currentMainOrder.orderLists.count) Pedidos")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showingAddOrder = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddOrder) {
            OrderScreen(mainOrder: currentMainOrder)
                .environmentObject(ordersMainViewModel)
                .environmentObject(clientsViewModel)
        }
        .sheet(item: $orderToEdit) { order in
            OrderScreen(mainOrder: currentMainOrder, orderToEdit: order)
                .environmentObject(ordersMainViewModel)
                .environmentObject(clientsViewModel)
        }
        .sheet(isPresented: $showingMoveOrders) {
            NavigationStack {
                List {
                    Section {
                        Button {
                            moveSelected(toMainOrderId: nil)
                        } label: {
                            Label("Nueva lista", systemImage: "plus")
                        }
                        .disabled(isSaving)
                    }

                    Section("Mover a") {
                        ForEach(destinationLists) { destination in
                            Button {
                                moveSelected(
                                    toMainOrderId: destination.orderId
                                )
                            } label: {
                                HStack {
                                    Text(displayName(for: destination))
                                    Spacer()
                                    Text("\(destination.orderLists.count)")
                                        .foregroundColor(.secondary)
                                }
                            }
                            .disabled(isSaving)
                        }
                    }
                }
                .navigationTitle("Mover pedidos")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") {
                            showingMoveOrders = false
                        }
                        .disabled(isSaving)
                    }
                }
                .overlay {
                    if isSaving {
                        ProgressView()
                    }
                }
            }
        }
        .confirmationDialog(
            "¿Realmente deseas eliminar el pedido?",
            isPresented: Binding(
                get: { orderToDelete != nil },
                set: { if !$0 { orderToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Eliminar", role: .destructive) {
                if let orderToDelete {
                    delete(orderToDelete)
                }
                orderToDelete = nil
            }
            Button("Cancelar", role: .cancel) {
                orderToDelete = nil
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

    private var currentMainOrder: OrderMain {
        ordersMainViewModel.ordersMain.first {
            $0.orderId == mainOrder.orderId
        } ?? mainOrder
    }

    private var destinationLists: [OrderMain] {
        ordersMainViewModel.ordersMain.filter {
            $0.orderId != mainOrder.orderId
        }
    }

    private var selectedOrders: [Order] {
        currentMainOrder.orderLists.filter {
            selectedOrderIds.contains($0.id)
        }
    }

    private func displayName(for mainOrder: OrderMain) -> String {
        let name = (mainOrder.nameOrder ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty {
            return name
        }
        if let millis = Int64(mainOrder.dateOrder ?? ""), millis > 0 {
            return String(millis).formattedDate(format: Constants.Date.FORMAT_2)
        }
        return "Lista sin nombre"
    }

    private func toggleSelection(_ order: Order) {
        if selectedOrderIds.contains(order.id) {
            selectedOrderIds.remove(order.id)
        } else {
            selectedOrderIds.insert(order.id)
        }
    }

    private func toggleBuy(_ order: Order) {
        Task {
            do {
                try await ordersMainViewModel.updateStatusOrder(order)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func delete(_ order: Order) {
        Task {
            do {
                try await ordersMainViewModel.deleteOrder(order)
                selectedOrderIds.remove(order.id)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func moveSelected(toMainOrderId: String?) {
        let orders = selectedOrders
        guard !orders.isEmpty else { return }

        isSaving = true

        Task {
            do {
                if let toMainOrderId {
                    try await ordersMainViewModel.moveOrders(
                        orders,
                        toMainOrderId: toMainOrderId
                    )
                } else {
                    try await ordersMainViewModel.moveOrdersToNewList(orders)
                }

                selectedOrderIds.removeAll()
                showingMoveOrders = false
            } catch {
                errorMessage = error.localizedDescription
            }

            isSaving = false
        }
    }
}
