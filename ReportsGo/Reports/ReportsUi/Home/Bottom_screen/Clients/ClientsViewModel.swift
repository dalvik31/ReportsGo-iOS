import Combine
import SwiftUI

@MainActor
class ClientsViewModel: ObservableObject {
    @Published var isLoading: Bool = false
    @Published var clients: [Client] = []
    @Published var genericTotalSold: Double = 0

    private let clientsRepository: ClientsRepositoryProtocol

    init(clientsRepository: ClientsRepositoryProtocol? = nil) {
        let repository = clientsRepository ?? ClientsRepository()
        self.clientsRepository = repository
    }

    func getClients() async {
        isLoading = true
        defer { isLoading = false }

        clients = await clientsRepository.getClients()
        genericTotalSold = await clientsRepository.getGenericTotalSold()
    }

    func createClient(_ client: Client) async throws {
        try await clientsRepository.createClient(client)
        await getClients()
    }

    func updateClient(_ client: Client) async throws {
        try await clientsRepository.updateClient(client)
        await getClients()
    }

    func deleteClient(_ client: Client) async throws {
        guard let clientId = client.id, !clientId.isEmpty, !client.isGeneric else { return }

        try await clientsRepository.deleteClient(clientId: clientId)
        await getClients()
    }

    func getClientHistory(client: Client) async -> [ClientHistoryItem] {
        await clientsRepository.getClientHistory(client: client)
    }

    func registerAbono(
        client: Client,
        amount: Double,
        concept: String
    ) async throws -> Double {
        let newDebt = try await clientsRepository.registerAbono(
            client: client,
            amount: amount,
            concept: concept
        )
        await getClients()
        return newDebt
    }
}
