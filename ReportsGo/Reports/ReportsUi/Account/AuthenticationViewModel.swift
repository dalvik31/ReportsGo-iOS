import Combine
import SwiftUI

@MainActor
class AuthenticationViewModel: ObservableObject {

    @Published var state: SignInState = .signedOut
    @Published var currentUser: AppUser?
    @Published var error: AuthError?
    @Published var signInMethod: String = "Unknown"
    @Published var isLoading: Bool = false
    @Published var isCheckingSession: Bool = true
    @Published var showNewPasswordForm: Bool = false
    @Published var infoMessage: String?
    @Published var pendingConfirmation: Bool = false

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
        defer { isCheckingSession = false }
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
                break // Apple se maneja desde el botón nativo.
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

    func signInWithApple(idToken: String, nonce: String) async {
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            currentUser = try await authRepository.signInWithApple(
                idToken: idToken,
                nonce: nonce
            )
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

    func signUp(email: String, password: String) async {
        isLoading = true
        error = nil
        infoMessage = nil
        pendingConfirmation = false
        defer { isLoading = false }

        do {
            if let user = try await authRepository.signUpWithEmail(
                email: email,
                password: password
            ) {
                currentUser = user
                state = .signedIn
                determineSignInMethod(for: user)
                UserDefaults.standard.set(true, forKey: "isLoggedIn")
            } else {
                pendingConfirmation = true
                infoMessage = "Cuenta creada. Revisa tu correo para confirmarla y luego inicia sesión."
            }
        } catch let authError as AuthError {
            self.error = authError
        } catch {
            self.error = .signUpFailed(description: error.localizedDescription)
        }
    }

    func sendPasswordReset(email: String) async -> Bool {
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            try await authRepository.sendPasswordReset(email: email)
            return true
        } catch let authError as AuthError {
            self.error = authError
            return false
        } catch {
            self.error = .signInFailed(description: error.localizedDescription)
            return false
        }
    }

    func handlePasswordResetURL(_ url: URL) async {
        do {
            try await authRepository.sessionFromURL(url)
            showNewPasswordForm = true
        } catch let authError as AuthError {
            self.error = authError
        } catch {
            self.error = .signInFailed(description: error.localizedDescription)
        }
    }

    func updatePassword(_ newPassword: String) async -> Bool {
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            try await authRepository.updatePassword(newPassword)
            showNewPasswordForm = false
            // Cierra la sesión de recuperación para entrar con la nueva.
            await signOut()
            return true
        } catch let authError as AuthError {
            self.error = authError
            return false
        } catch {
            self.error = .signInFailed(description: error.localizedDescription)
            return false
        }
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
