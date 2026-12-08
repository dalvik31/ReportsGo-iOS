import Foundation

protocol FinancesRepositoryProtocol {
    /// Ventas/abonos con `sale_date` en [initialMillis, finalMillis).
    /// El límite final es exclusivo: para incluir todo un día se pasa
    /// el inicio del día siguiente.
    func getFinances(
        initialMillis: Int64,
        finalMillis: Int64
    ) async throws -> [Sale]
}
