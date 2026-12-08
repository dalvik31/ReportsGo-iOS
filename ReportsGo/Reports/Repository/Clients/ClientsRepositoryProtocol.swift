//
//  ClientsRepositoryProtocol.swift
//  ReportsGo
//
//  Created by Emmanuel Pacheco on 21/11/25.
//

protocol ClientsRepositoryProtocol {
    func getClients() async -> [Client]
    func createClient(_ client: Client) async throws
    func updateClient(_ client: Client) async throws
    func deleteClient(clientId: String) async throws

    /// Total vendido al cliente genérico, sin contar abonos.
    func getGenericTotalSold() async -> Double

    /// Historial de ventas y abonos de un cliente. Para el genérico se
    /// consulta por `client_legacy_id = "Genérico"`.
    func getClientHistory(client: Client) async -> [ClientHistoryItem]

    /// Registra un abono con la RPC `register_abono` y devuelve la deuda nueva.
    func registerAbono(client: Client, amount: Double, concept: String) async throws -> Double
}
