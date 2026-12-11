//
//  AuthRepositoryProtocol.swift
//  ReportsGo
//
//  Created by Emmanuel Pacheco on 21/11/25.
//

import Foundation

// Authentication repository protocol
protocol AuthRepositoryProtocol {
    func getCurrentUser() async -> AppUser?
    func signInWithEmail(email: String, password: String) async throws -> AppUser
    func signUpWithEmail(email: String, password: String) async throws -> AppUser?
    func signOut() async throws
    func sendEmailVerification() async throws
    func signInWithGoogle() async throws -> AppUser
    func signInWithApple(idToken: String, nonce: String) async throws -> AppUser
    func sendPasswordReset(email: String) async throws
    func sessionFromURL(_ url: URL) async throws
    func updatePassword(_ newPassword: String) async throws
    
    /*
     func signInWithApple(onCompletion: @escaping (Result<User, Error>) -> Void)
   
     func sendPasswordReset(email: String) async throws
     
     func updateUserProfile(displayName: String?, photoURL: URL?) async throws
     func deleteAccount() async throws
     func reauthenticate(email: String, password: String) async throws
     func updateEmail(email: String) async throws
     func updatePassword(password: String) async throws*/
}
