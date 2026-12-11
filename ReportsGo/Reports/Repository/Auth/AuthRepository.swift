import Foundation
import GoogleSignIn
import Supabase
import UIKit

/// Auth con Supabase. Reemplaza a FirebaseAuthRepository.
/// Misma interfaz (AuthRepositoryProtocol), así el ViewModel no cambia
/// de forma, solo el repositorio que se le inyecta.
///
/// Requisito: en el Dashboard de Supabase → Authentication → Providers,
/// Google debe estar habilitado con el Client ID y el Secret de Google
/// Cloud (si Android ya inicia sesión con Google por Supabase, ya está).
/// El inicio con email/contraseña usa los mismos usuarios que ya existen
/// en Supabase Auth (misma cuenta que en Android).
final class AuthRepository: AuthRepositoryProtocol {

    private var client: SupabaseClient { SupabaseManager.shared.client }

    /// Email pendiente de confirmación (después de un signUp sin sesión).
    private var pendingVerificationEmail: String?

    func getCurrentUser() async -> AppUser? {
        guard let session = try? await client.auth.session else { return nil }
        return appUser(from: session.user)
    }

    func signInWithEmail(email: String, password: String) async throws -> AppUser {
        do {
            let session = try await client.auth.signIn(email: email, password: password)
            return appUser(from: session.user, providerOverride: "email")
        } catch {
            let message = error.localizedDescription
            if message.localizedCaseInsensitiveContains("invalid login credentials") {
                throw AuthError.signInFailed(
                    description: "El correo o la contraseña no coinciden."
                )
            }
            throw AuthError.signInFailed(description: message)
        }
    }

    func signUpWithEmail(email: String, password: String) async throws -> AppUser? {
        do {
            let response = try await client.auth.signUp(email: email, password: password)
            pendingVerificationEmail = email
            // Si el proyecto exige confirmar el correo, signUp no deja
            // sesión: la cuenta existe pero hay que confirmarla primero.
            guard response.session != nil else {
                // Cuenta creada, falta confirmar el correo.
                return nil
            }
            return appUser(from: response.user, providerOverride: "email")
        } catch let authError as AuthError {
            throw authError
        } catch {
            let message = error.localizedDescription
            if message.localizedCaseInsensitiveContains("already registered")
                || message.localizedCaseInsensitiveContains("already exists") {
                throw AuthError.signUpFailed(
                    description: "Ese correo ya tiene una cuenta. Inicia sesión."
                )
            }
            if message.localizedCaseInsensitiveContains("password") {
                throw AuthError.signUpFailed(
                    description: "La contraseña debe tener al menos 6 caracteres."
                )
            }
            throw AuthError.signUpFailed(description: message)
        }
    }

    func signInWithApple(idToken: String, nonce: String) async throws -> AppUser {
        do {
            let session = try await client.auth.signInWithIdToken(
                credentials: OpenIDConnectCredentials(
                    provider: .apple,
                    idToken: idToken,
                    nonce: nonce
                )
            )
            return appUser(from: session.user, providerOverride: "apple")
        } catch {
            throw AuthError.signInFailed(description: error.localizedDescription)
        }
    }

    func sendPasswordReset(email: String) async throws {
        do {
            try await client.auth.resetPasswordForEmail(
                email,
                redirectTo: URL(string: "myapp://reset-password")
            )
        } catch {
            throw AuthError.signInFailed(description: error.localizedDescription)
        }
    }

    func sessionFromURL(_ url: URL) async throws {
        do {
            _ = try await client.auth.session(from: url)
        } catch {
            throw AuthError.signInFailed(description: error.localizedDescription)
        }
    }

    func updatePassword(_ newPassword: String) async throws {
        do {
            _ = try await client.auth.update(
                user: UserAttributes(password: newPassword)
            )
        } catch {
            throw AuthError.signInFailed(description: error.localizedDescription)
        }
    }

    func signOut() async throws {
        // Cierra sesión de Google si aplica.
        GIDSignIn.sharedInstance.signOut()

        do {
            try await client.auth.signOut()
        } catch {
            throw AuthError.signOutFailed(description: error.localizedDescription)
        }
    }

    func sendEmailVerification() async throws {
        var email = pendingVerificationEmail
        if email == nil {
            email = try? await client.auth.session.user.email
        }

        guard let email else {
            throw AuthError.userNotFound
        }

        do {
            try await client.auth.resend(email: email, type: .signup)
        } catch {
            throw AuthError.signInFailed(description: error.localizedDescription)
        }
    }

    func signInWithGoogle() async throws -> AppUser {
        // Sesión de Google existente.
        if GIDSignIn.sharedInstance.hasPreviousSignIn() {
            do {
                let result = try await GIDSignIn.sharedInstance.restorePreviousSignIn()
                return try await authenticateGoogleUser(for: result)
            } catch {
                throw AuthError.signInFailed(description: error.localizedDescription)
            }
        } else {
            // Presenta el flujo de Google.
            guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let rootViewController = windowScene.windows.first?.rootViewController else {
                throw AuthError.noRootViewController
            }

            do {
                let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController)
                return try await authenticateGoogleUser(for: result.user)
            } catch {
                throw AuthError.signInFailed(description: error.localizedDescription)
            }
        }
    }

    private func authenticateGoogleUser(for user: GIDGoogleUser?) async throws -> AppUser {
        guard let idToken = user?.idToken?.tokenString else {
            throw AuthError.invalidCredential
        }

        do {
            let session = try await client.auth.signInWithIdToken(
                credentials: OpenIDConnectCredentials(
                    provider: .google,
                    idToken: idToken,
                    accessToken: user?.accessToken.tokenString
                )
            )
            return appUser(from: session.user, providerOverride: "google")
        } catch {
            throw AuthError.signInFailed(description: error.localizedDescription)
        }
    }

    // MARK: - Mapeo

    private func appUser(from user: Supabase.User, providerOverride: String? = nil) -> AppUser {
        AppUser(
            id: user.id.uuidString,
            email: user.email,
            isEmailVerified: user.emailConfirmedAt != nil,
            displayName: displayName(from: user),
            photoURL: photoURL(from: user),
            provider: providerOverride ?? provider(from: user),
            lastSignInDate: user.lastSignInAt
        )
    }

    private func provider(from user: Supabase.User) -> String? {
        // appMetadata["provider"] es el primer proveedor con el que se
        // registró la cuenta, no necesariamente el de esta sesión.
        if let identities = user.identities, !identities.isEmpty {
            return identities.max {
                ($0.lastSignInAt ?? .distantPast) < ($1.lastSignInAt ?? .distantPast)
            }?.provider
        }

        guard let value = user.appMetadata["provider"],
              let data = try? JSONEncoder().encode(value),
              let provider = try? JSONDecoder().decode(String.self, from: data) else {
            return nil
        }
        return provider
    }

    private func displayName(from user: Supabase.User) -> String? {
        for key in ["full_name", "name"] {
            if let value = user.userMetadata[key],
               let data = try? JSONEncoder().encode(value),
               let name = try? JSONDecoder().decode(String.self, from: data) {
                return name
            }
        }
        return nil
    }

    private func photoURL(from user: Supabase.User) -> URL? {
        for key in ["avatar_url", "picture"] {
            if let value = user.userMetadata[key],
               let data = try? JSONEncoder().encode(value),
               let urlString = try? JSONDecoder().decode(String.self, from: data),
               let url = URL(string: urlString) {
                return url
            }
        }
        return nil
    }
}
