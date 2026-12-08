import Combine
import Foundation

@MainActor
class FinancesViewModel: ObservableObject {
    @Published var isLoading: Bool = false
    @Published var financesList: [Sale] = []
    @Published var errorMessage: String?

    // Por defecto, hoy completo: desde el inicio de hoy hasta el
    // inicio de mañana (límite final exclusivo).
    @Published var initialDate: Date = Calendar.current.startOfDay(for: Date())
    @Published var finalDate: Date = Calendar.current.startOfDay(for: Date())

    private let financesRepository: FinancesRepositoryProtocol
    private var loadRequestId = 0

    init(financesRepository: FinancesRepositoryProtocol? = nil) {
        self.financesRepository = financesRepository ?? FinancesRepository()
    }

    /// Ingresos: solo contado y abonos, igual que Android.
    var totalSales: Double {
        financesList
            .filter { !$0.isCancelSale }
            .filter { $0.paymentType == .PAY || $0.paymentType == .CASH }
            .reduce(0) { $0 + $1.amount }
    }

    /// Inversión: contado, abonos y crédito, igual que Android.
    var totalInvestment: Double {
        financesList
            .filter { !$0.isCancelSale }
            .filter {
                $0.paymentType == .PAY
                    || $0.paymentType == .CASH
                    || $0.paymentType == .CREDIT
            }
            .reduce(0) { $0 + $1.investment }
    }

    var totalProfit: Double {
        totalSales - totalInvestment
    }

    func loadFinances() async {
        loadRequestId += 1
        let requestId = loadRequestId

        isLoading = true
        errorMessage = nil
        financesList = []
        defer {
            if requestId == loadRequestId {
                isLoading = false
            }
        }

        let calendar = Calendar.current
        let initialDay = calendar.startOfDay(for: initialDate)
        let finalDay = calendar.startOfDay(for: finalDate)

        // Si el rango viene invertido, se usa el mismo día inicial.
        let lastDay = max(initialDay, finalDay)
        guard let dayAfterFinal = calendar.date(
            byAdding: .day,
            value: 1,
            to: lastDay
        ) else {
            errorMessage = "Fecha final inválida."
            return
        }

        let initialMillis = Int64(initialDay.timeIntervalSince1970 * 1000)
        let finalMillis = Int64(dayAfterFinal.timeIntervalSince1970 * 1000)

        do {
            let sales = try await financesRepository.getFinances(
                initialMillis: initialMillis,
                finalMillis: finalMillis
            )

            // Si mientras cargaba cambió el rango, esta respuesta ya
            // no corresponde a las fechas en pantalla.
            guard requestId == loadRequestId else { return }
            financesList = sales
        } catch {
            guard requestId == loadRequestId else { return }
            financesList = []
            errorMessage = error.localizedDescription
            print("Error al cargar finanzas: \(error.localizedDescription)")
        }
    }
}
