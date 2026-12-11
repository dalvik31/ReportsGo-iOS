//
//  LoginView.swift
//  DalvikNotes
//
//  Created by Emmanuel Pacheco on 13/11/25.
//

import AuthenticationServices
import CryptoKit
import SwiftUI

struct AccountScreen: View {
    @State private var email: String = "znyem13@gmail.com"
    @State private var password: String = "123456"
    @State private var showResetPasswordAlert: Bool = false
    @State private var resetPasswordEmail: String = ""
    @State private var showPasswordResetConfirmation: Bool = false
    @FocusState private var emailIsFocused: Bool
    @FocusState private var passwordIsFocused: Bool
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @State private var appleNonce: String = ""
    
    var body: some View {
        ScrollView {
        VStack(spacing: 0) {

            VStack(spacing: 5) {
                Image(.logo)
                    .resizable()
                    .renderingMode(.template)
                    .scaledToFit()
                    .frame(width: 250, height: 300)
                    .colorMultiply(Color.PrimaryBlack)
            }
        
            VStack(spacing: 0) {
                TextField("Email", text: $email)
                    .withLoginStyles()
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .submitLabel(.next)
                    .focused($emailIsFocused)
                    .onSubmit {
                        emailIsFocused = false
                        passwordIsFocused = true
                    }
                
                SecureField("Password", text: $password)
                    .withSecureFieldStyles()
                    .submitLabel(.go)
                    .focused($passwordIsFocused)
                    .onSubmit {
                        signIn()
                    }
                
                // Forgot Password Link
                HStack {
                    Spacer()
                    Button {
                        resetPasswordEmail = email
                        showResetPasswordAlert = true
                    } label: {
                        Text("ForgotPassword")
                            .foregroundColor(Color.PrimaryBlack)
                            .font(.footnote)
                    }
                }
                .padding(.bottom, 20)
                
                // Mensajes de error e info (banner suave)
                if let error = authViewModel.error {
                    AuthBanner(
                        message: error.localizedDescription,
                        systemImage: "exclamationmark",
                        color: .red
                    )
                    .padding(.bottom, 12)
                    .transition(.opacity)
                }
                
                if let infoMessage = authViewModel.infoMessage {
                    AuthBanner(
                        message: infoMessage,
                        systemImage: "checkmark",
                        color: .green,
                        actionTitle: authViewModel.pendingConfirmation
                            ? "Reenviar correo"
                            : nil
                    ) {
                        Task {
                            await authViewModel.sendEmailVerification()
                        }
                    }
                    .padding(.bottom, 12)
                }
                
                // Sign In Button
                Button("SignIn") {
                    signIn()
                }
                .buttonStyle(PrimaryButton())
                .disabled(email.isEmpty || password.isEmpty)
                .padding(.bottom, 15)
                
                Button("SignUp") {
                    signUp()
                }
                .buttonStyle(SecondaryButton())
                .disabled(email.isEmpty || password.isEmpty)
                
                /*Button(action: { /* action */ }) {
                 Text("Save") // This will be ignored if you pass title + systemIconName to the style
                 }
                 .buttonStyle(SecondaryButton(title: "SignInWithGoogle", iconName: "GoogleIcon"))*/
                /*Button("SignUp") {
                 print("Button tapped!")
                 }
                 .buttonStyle(SecondaryButton())
                 .disabled(email.isEmpty || password.isEmpty)*/
                /*Button(action: signIn) {
                 /*if authViewModel.isLoading {
                  ProgressView()
                  .tint(.white)
                  } else {*/
                 Text("SignIn")
                 .foregroundColor(.PrimaryWhite)
                 .font(.headline)
                 .frame(maxWidth: .infinity)
                 .padding()
                 .background(Color.PrimaryBlack)
                 .cornerRadius(10)
                 //}
                 }*/
            
                
                
                // Sign Up Button
                /*Button(action: signUp) {
                 Text("SignUp")
                 .foregroundStyle(
                 Color.PrimaryBlack
                 ) // Change text color to white
                 .font(.headline)
                 .frame(maxWidth: .infinity)
                 .padding()
                 .cornerRadius(10)
                 }
                 .disabled(
                 email.isEmpty || password.isEmpty /*|| authViewModel.isLoading*/
                 )*/
            }
            .padding(.horizontal)
            
            // OR Divider
            HStack {
                VStack { Divider() }
                Text("o")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                VStack { Divider() }
            }
            .padding(.vertical, 30)
            .padding(.horizontal)
            
            // Social Login Options

            Button("SignInWithGoogle") {
                Task { await signInWithGoogle() }
            }
            .buttonStyle(
                PrimaryIconButton(
                    title: "SignInWithGoogle",
                    iconName: "GoogleIcon"
                )
            )
            .disabled(authViewModel.isLoading)
            .padding(.horizontal)
            .padding(.top)

            SignInWithAppleButton(.signIn) { request in
                appleNonce = UUID().uuidString
                request.requestedScopes = [.fullName, .email]
                request.nonce = sha256(appleNonce)
            } onCompletion: { result in
                handleAppleSignIn(result)
            }
            .signInWithAppleButtonStyle(.black)
            .frame(height: 50)
            .cornerRadius(10)
            .disabled(authViewModel.isLoading)
            .padding(.horizontal)
            .padding(.top, 12)
            
        
            /*Button("SignUp") {
             print("Button tapped!")
             }
             .buttonStyle(SecondaryButton())
             .disabled(email.isEmpty || password.isEmpty)*/
            
            //SocialLoginView()
        }
        .padding(.horizontal)
        .padding(.vertical, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .alert("ResetPassword", isPresented: $showResetPasswordAlert) {
            TextField("enterEmail", text: $resetPasswordEmail)
                .autocapitalization(.none)
                .keyboardType(.emailAddress)
            
            Button("Cancel", role: .cancel) {}
            
            Button("ResetPassword") {
                Task {
                    let sent = await authViewModel.sendPasswordReset(
                        email: resetPasswordEmail
                    )
                    if sent {
                        showPasswordResetConfirmation = true
                    }
                }
            }
        } message: {
            Text(
                "EnterYourEmailToSendResetPasswordEmail"
            )
        }
        .alert(
            "ResetEmailSent",
            isPresented: $showPasswordResetConfirmation
        ) {
            Button("Accept", role: .cancel) {
                
            }
        } message: {
            Text("CheckEmail")
        }
        .onTapGesture {
            hideKeyboard()
        }
    }
    
    // Helper methods
    private func signIn() {
        Task {
            await authViewModel.login(with: .emailAndPassword(
                email: email,
                password: password
            ))
        }
    }
    
    private func signUp() {
        Task {
            await authViewModel.signUp(email: email, password: password)
        }
    }
    
    private func signInWithGoogle() async {
        await authViewModel.login(with: .signInWithGoogle)
    }

    private func handleAppleSignIn(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential
                    as? ASAuthorizationAppleIDCredential,
                  let identityToken = credential.identityToken,
                  let idToken = String(data: identityToken, encoding: .utf8)
            else {
                return
            }
            Task {
                await authViewModel.signInWithApple(
                    idToken: idToken,
                    nonce: appleNonce
                )
            }
        case .failure:
            // Cancelado por el usuario o error de Apple: no mostrar nada.
            break
        }
    }

    private func sha256(_ input: String) -> String {
        let hash = SHA256.hash(data: Data(input.utf8))
        return hash.map { String(format: "%02x", $0) }.joined()
    }
}



struct AuthBanner: View {
    let message: String
    let systemImage: String
    let color: Color
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 20, height: 20)
                .background(color)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 6) {
                Text(message)
                    .font(.footnote)
                    .foregroundColor(color)
                    .multilineTextAlignment(.leading)

                if let actionTitle, let action {
                    Button(actionTitle) {
                        action()
                    }
                    .font(.footnote)
                    .fontWeight(.semibold)
                    .foregroundColor(color)
                    .underline()
                }
            }

            Spacer()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.10))
        .cornerRadius(12)
    }
}

struct Login_Previews: PreviewProvider {
    static var previews: some View {
        AccountScreen()
        /* .environmentObject(AuthenticationViewModel(
         authRepository: FirebaseAuthRepository()
         ))*/
    }
}
