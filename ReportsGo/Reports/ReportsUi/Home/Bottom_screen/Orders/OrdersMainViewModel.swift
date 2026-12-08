import Combine
import SwiftUI

@MainActor
class OrdersMainViewModel: ObservableObject {
    @Published var isLoading: Bool = false
    @Published var ordersMain: [OrderMain] = []
    @Published var error: OrdersError?
    @Published var errorMessage: String?

    private let ordersRepository: OrdersRepositoryProtocol

    init(ordersRepository: OrdersRepositoryProtocol? = nil) {
        let repository = ordersRepository ?? OrdersRepository()
        self.ordersRepository = repository
    }

    func getOrdersMain() async {
        isLoading = true
        error = nil
        errorMessage = nil
        defer { isLoading = false }

        do {
            ordersMain = try await ordersRepository.getMainOrders()
            try await syncMainOrderStatuses()
        } catch {
            errorMessage = error.localizedDescription
            print(error.localizedDescription)
        }
    }

    func suggestedMainOrderName(for date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "d 'de' MMMM 'de' yyyy"
        return "Pedidos del \(formatter.string(from: date))"
    }

    func currentSeason() -> OrderSeason {
        Self.currentSeason(for: Date())
    }

    func createMainOrder() async throws {
        let now = Date()
        let millis = Int64(now.timeIntervalSince1970 * 1000)

        var mainOrder = OrderMain()
        mainOrder.orderId = UUID().uuidString
        mainOrder.nameOrder = suggestedMainOrderName(for: now)
        mainOrder.dateOrder = String(millis)
        mainOrder.orderDate = Self.orderDateText(for: now)
        mainOrder.orderStatus = .IN_PROGRESS
        mainOrder.orderSeason = Self.currentSeason(for: now)
        mainOrder.orderLists = []

        try await ordersRepository.createMainOrder(mainOrder)
        await getOrdersMain()
    }

    func createMainOrder(_ mainOrder: OrderMain) async throws {
        try await ordersRepository.createMainOrder(mainOrder)
        await getOrdersMain()
    }

    func updateStatusMainOrder(_ mainOrder: OrderMain) async throws {
        guard let mainOrderId = mainOrder.orderId, !mainOrderId.isEmpty else { return }

        let newStatus: OrderStatus = mainOrder.orderStatus == .DONE
            ? .IN_PROGRESS
            : .DONE

        try await ordersRepository.updateStatusMainOrder(
            mainOrderId: mainOrderId,
            status: newStatus
        )
        await getOrdersMain()
    }

    func deleteMainOrder(_ mainOrder: OrderMain) async throws {
        guard let mainOrderId = mainOrder.orderId, !mainOrderId.isEmpty else { return }

        try await ordersRepository.deleteMainOrder(mainOrderId: mainOrderId)
        await getOrdersMain()
    }

    func createOrder(_ order: Order) async throws {
        try await ordersRepository.createOrder(order)
        await getOrdersMain()
    }

    func updateOrder(_ order: Order) async throws {
        try await ordersRepository.updateOrder(order)
        await getOrdersMain()
    }

    func updateStatusOrder(_ order: Order) async throws {
        try await ordersRepository.updateStatusOrder(
            orderId: order.orderId ?? "",
            mainOrderId: order.orderListId ?? "",
            buy: !(order.orderBuy ?? false)
        )
        await getOrdersMain()
    }

    func deleteOrder(_ order: Order) async throws {
        try await ordersRepository.deleteOrder(
            orderId: order.orderId ?? "",
            mainOrderId: order.orderListId ?? ""
        )
        await getOrdersMain()
    }

    func moveOrders(_ orders: [Order], toMainOrderId: String) async throws {
        try await ordersRepository.moveOrders(orders, toMainOrderId: toMainOrderId)
        await getOrdersMain()
    }

    func moveOrdersToNewList(_ orders: [Order]) async throws {
        let now = Date()
        let millis = Int64(now.timeIntervalSince1970 * 1000)
        let newMainOrderId = UUID().uuidString

        var mainOrder = OrderMain()
        mainOrder.orderId = newMainOrderId
        mainOrder.nameOrder = suggestedMainOrderName(for: now)
        mainOrder.dateOrder = String(millis)
        mainOrder.orderDate = Self.orderDateText(for: now)
        mainOrder.orderStatus = .IN_PROGRESS
        mainOrder.orderSeason = Self.currentSeason(for: now)
        mainOrder.orderLists = []

        try await ordersRepository.createMainOrder(mainOrder)
        try await ordersRepository.moveOrders(orders, toMainOrderId: newMainOrderId)
        await getOrdersMain()
    }

    /// Igual que Android: una lista con todos los pedidos comprados pasa a
    /// DONE y una DONE con pedidos sin comprar vuelve a IN_PROGRESS.
    private func syncMainOrderStatuses() async throws {
        var changed = false

        for mainOrder in ordersMain where !mainOrder.orderLists.isEmpty {
            guard let mainOrderId = mainOrder.orderId, !mainOrderId.isEmpty else {
                continue
            }

            let allBought = mainOrder.orderLists.allSatisfy { $0.orderBuy ?? false }

            if allBought && mainOrder.orderStatus == .IN_PROGRESS {
                try await ordersRepository.updateStatusMainOrder(
                    mainOrderId: mainOrderId,
                    status: .DONE
                )
                changed = true
            } else if !allBought && mainOrder.orderStatus == .DONE {
                try await ordersRepository.updateStatusMainOrder(
                    mainOrderId: mainOrderId,
                    status: .IN_PROGRESS
                )
                changed = true
            }
        }

        if changed {
            ordersMain = try await ordersRepository.getMainOrders()
        }
    }

    private static func orderDateText(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "dd/MMMM/yy"
        return formatter.string(from: date)
    }

    private static func currentSeason(for date: Date) -> OrderSeason {
        let calendar = Calendar.current
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)

        // Mismo criterio que SeasonUtils en Android.
        if (month == 3 && day >= 19) || (month == 9 && day <= 23) || (4...8).contains(month) {
            return .SPRING
        }
        return .FALL
    }
}
