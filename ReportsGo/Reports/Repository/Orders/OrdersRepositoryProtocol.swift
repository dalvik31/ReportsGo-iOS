//
//  OrdersRepositoryProtocol.swift
//  ReportsGo
//
//  Created by Emmanuel Pacheco on 21/11/25.
//

protocol OrdersRepositoryProtocol {
    func getMainOrders() async throws -> [OrderMain]
    func getOrders(mainOrderId: String) async throws -> [Order]
    func createMainOrder(_ mainOrder: OrderMain) async throws
    func updateStatusMainOrder(mainOrderId: String, status: OrderStatus) async throws
    func deleteMainOrder(mainOrderId: String) async throws
    func createOrder(_ order: Order) async throws
    func updateOrder(_ order: Order) async throws
    func updateStatusOrder(orderId: String, mainOrderId: String, buy: Bool) async throws
    func deleteOrder(orderId: String, mainOrderId: String) async throws
    func moveOrders(_ orders: [Order], toMainOrderId: String) async throws
}
