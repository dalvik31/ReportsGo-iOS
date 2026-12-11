//
//  ContentView.swift
//  DalvikNotes
//
//  Created by Emmanuel Pacheco on 11/11/25.
//

import SwiftUI

struct MainView: View {
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @EnvironmentObject var ordersMainViewModel: OrdersMainViewModel
    @State private var newPassword: String = ""
    @State private var confirmPassword: String = ""
    
        
    private var isPersistedLogin: Bool {
        UserDefaults.standard.bool(forKey: "isLoggedIn")
    }
        
    var body: some View {
        NavigationStack {
       
            Group {
                if authViewModel.isCheckingSession {
                    LoadingView()
                } else if authViewModel.state == .signedIn ||
                    (isPersistedLogin && authViewModel.currentUser != nil) {
                    HomeScreen()
                } else {
                    AccountScreen()
                }
  
            }
            .animation(.easeInOut, value: authViewModel.state)
        }
        .overlay {
      
            if authViewModel.isLoading {
                LoadingView()
            }
        }
        .sheet(isPresented: $authViewModel.showNewPasswordForm) {
            VStack(spacing: 16) {
                Text("Nueva contraseña")
                    .font(.title2)
                    .fontWeight(.bold)

                SecureField("Nueva contraseña", text: $newPassword)
                    .textContentType(.newPassword)
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)

                SecureField("Confirmar contraseña", text: $confirmPassword)
                    .textContentType(.newPassword)
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)

                if !confirmPassword.isEmpty && newPassword != confirmPassword {
                    Text("Las contraseñas no coinciden.")
                        .font(.footnote)
                        .foregroundColor(.red)
                }

                if let error = authViewModel.error {
                    Text(error.localizedDescription)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                }

                Button("Guardar contraseña") {
                    Task {
                        let updated = await authViewModel.updatePassword(newPassword)
                        if updated {
                            newPassword = ""
                            confirmPassword = ""
                        }
                    }
                }
                .buttonStyle(PrimaryButton())
                .disabled(
                    newPassword.count < 6
                        || newPassword != confirmPassword
                        || authViewModel.isLoading
                )
            }
            .padding()
            .presentationDetents([.medium])
        }
        .alert(item: orderErrorBinding) { OrdersError in
            Alert(
                title: Text("Error"),
                message: Text(
                    OrdersError.errorDescription ?? "An unknown error occurred"
                ),
                dismissButton: .default(Text("Accept"))
            )
        }
    }
        
   
    
    private var orderErrorBinding: Binding<IdentifiableOrderError?> {
        Binding<IdentifiableOrderError?>(
            get: {
          
                guard let error = ordersMainViewModel.error else { return nil }
                return IdentifiableOrderError(error: error)
            },
            set: { _ in ordersMainViewModel.error = nil }
        )
    }
}


struct IdentifiableError: Identifiable {
    let id = UUID()
    let error: AuthError
    
    var errorDescription: String? {
        error.localizedDescription
    }
}

struct IdentifiableOrderError: Identifiable {
    let id = UUID()
    let error: OrdersError
    
    var errorDescription: String? {
        error.localizedDescription
    }

}


struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        MainView().environmentObject(AuthenticationViewModel(
            authRepository: AuthRepository()
        )
        )
   
    }
  
}
