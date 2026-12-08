import Foundation

/// Usuario de la app, sin depender del proveedor de auth.
/// Antes este rol lo tenía el `User` de Firebase; ahora el repositorio
/// de Supabase lo construye a partir de `Supabase.User`.
struct AppUser: Identifiable, Equatable {
    /// UUID de Supabase Auth. Es el mismo `user_id` de las filas
    /// (productos, clientes, pedidos, ventas) y de las políticas RLS.
    let id: String
    let email: String?
    let isEmailVerified: Bool
    let displayName: String?
    let photoURL: URL?
    /// Proveedor con el que inició sesión: "email", "google", "apple".
    let provider: String?
    /// Último inicio de sesión registrado por Supabase Auth.
    let lastSignInDate: Date?
}
