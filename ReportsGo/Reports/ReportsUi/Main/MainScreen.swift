import GoogleSignIn
import SwiftData
import SwiftUI

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ app: UIApplication,
        open url: URL,
        options: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
        return GIDSignIn.sharedInstance.handle(url)
    }

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication
            .LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Google Sign-In se configura con el CLIENT_ID del
        // GoogleService-Info.plist (el mismo archivo sigue en el proyecto).
        if let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
           let plist = NSDictionary(contentsOfFile: path),
           let clientID = plist["CLIENT_ID"] as? String {
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        }

        return true
    }
}

@main
struct MainScreen: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate

    @StateObject var authViewModel: AuthenticationViewModel
    @StateObject var ordersMainViewModel: OrdersMainViewModel
    @StateObject var clientOrdersMainViewModel: ClientsViewModel
    @StateObject var productsMainViewModel: ProductsViewModel
    @StateObject var financesViewModel: FinancesViewModel
    @StateObject var salesViewModel: SalesViewModel

    init() {
        _authViewModel = StateObject(
            wrappedValue: AuthenticationViewModel(
                authRepository: AuthRepository()
            )
        )
        _ordersMainViewModel = StateObject(
            wrappedValue: OrdersMainViewModel(
                ordersRepository: OrdersRepository()
            )
        )
        _clientOrdersMainViewModel = StateObject(
            wrappedValue: ClientsViewModel(
                clientsRepository: ClientsRepository()
            )
        )
        _productsMainViewModel = StateObject(
            wrappedValue: ProductsViewModel(
                productsRepository: ProductsRepository()
            )
        )
        _financesViewModel = StateObject(
            wrappedValue: FinancesViewModel(
                financesRepository: FinancesRepository()
            )
        )
        _salesViewModel = StateObject(
            wrappedValue: SalesViewModel(
                salesRepository: SalesRepository()
            )
        )
    }
    var body: some Scene {
        WindowGroup {
            MainView().environmentObject(authViewModel).environmentObject(
                ordersMainViewModel
            ).environmentObject(clientOrdersMainViewModel).environmentObject(
                productsMainViewModel
            ).environmentObject(financesViewModel).environmentObject(
                salesViewModel
            ).onOpenURL { url in
                if url.host == "reset-password" {
                    Task {
                        await authViewModel.handlePasswordResetURL(url)
                    }
                } else {
                    GIDSignIn.sharedInstance.handle(url)
                }
            }
        }
    }
}
