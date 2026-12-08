import Combine
import SwiftUI

@MainActor
class AuthenticationViewModel: ObservableObject {

    @Published var state: SignInState = .signedOut
    @Published var currentUser: AppUser?
    @Published var error: AuthError?
    @Published var signInMethod: String = "Unknown"
    @Published var isLoading: Bool = false

    private let authRepository: AuthRepositoryProtocol

    init(authRepository: AuthRepositoryProtocol? = nil) {
        let repository = authRepository ?? AuthRepository()
        self.authRepository = repository
        Task {
            await checkAuthenticationState()
        }
    }

    private func determineSignInMethod(for user: AppUser) {
        switch user.provider {
        case "google":
            signInMethod = "Google"
        case "apple":
            signInMethod = "Apple"
        case "email":
            signInMethod = "Email / Password"
        default:
            signInMethod = user.provider ?? "Unknown"
        }
    }

    private func checkAuthenticationState() async {
        self.currentUser = await authRepository.getCurrentUser()

        if let user = currentUser {
            self.state = .signedIn
            determineSignInMethod(for: user)
        } else {
            self.state = .signedOut
        }
    }

    func login(with loginOption: LoginOption) async {
        isLoading = true
        error = nil

        defer { isLoading = false }

        do {
            switch loginOption {
            case .signInWithApple:
                try await signInWithApple()
            case let .emailAndPassword(email, password):
                try await signInWithEmail(email: email, password: password)
            case .signInWithGoogle:
                try await signInWithGoogle()
            }

            // Sin listener de auth: el estado se fija aquí.
            state = .signedIn
            if let user = currentUser {
                determineSignInMethod(for: user)
            }
            UserDefaults.standard.set(true, forKey: "isLoggedIn")

        } catch let authError as AuthError {
            self.error = authError
        } catch {
            self.error = .signInFailed(description: error.localizedDescription)
        }
    }

    func signInWithEmail(email: String, password: String) async throws {
        self.currentUser = try await authRepository
            .signInWithEmail(email: email, password: password)
    }

    func signInWithGoogle() async throws {
        self.currentUser = try await authRepository.signInWithGoogle()
    }

    func signInWithApple() async throws {
        /* Sin cambios: sigue pendiente como en Firebase. */
    }

    func sendEmailVerification() async {
        isLoading = true
        error = nil

        do {
            try await authRepository.sendEmailVerification()
        } catch {
            self.error = error as? AuthError
        }

        isLoading = false
    }

    func signOut() async {
        isLoading = true
        error = nil

        do {
            try await authRepository.signOut()
            UserDefaults.standard.set(false, forKey: "isLoggedIn")
            state = .signedOut
            currentUser = nil
        } catch {
            self.error = error as? AuthError ??
                .signOutFailed(description: error.localizedDescription)
        }

        isLoading = false
    }
}
