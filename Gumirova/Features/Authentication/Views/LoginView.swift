import SwiftUI

struct LoginView: View {
    @Binding var isLoggedIn: Bool
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Logo
                Image(systemName: "leaf.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.green)
                    .padding(.top, 50)
                
                Text("Gumirova")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Text("Салон красоты")
                    .font(.title2)
                    .foregroundColor(.secondary)
                    .padding(.bottom, 30)
                
                // Login form
                VStack(spacing: 16) {
                    CustomTextField(
                        title: "Имя пользователя",
                        placeholder: "Введите логин",
                        text: $username,
                        icon: "person",
                        autocapitalization: .never
                    )
                    
                    PasswordTextField(
                        title: "Пароль",
                        text: $password,
                        validationResult: nil
                    )
                }
                .padding(.horizontal, 24)
                
                // Login button
                PrimaryButton("Войти", isLoading: isLoading, isDisabled: isLoading || username.isEmpty || password.isEmpty) {
                    login()
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                
                Spacer()
                
                // Demo mode info
                VStack(spacing: 10) {
                    Text("Демо-режим")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text("Используйте любые данные для входа")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.bottom, 30)
            }
            .navigationTitle("")
            .navigationBarHidden(true)
        }
        .alert("Вход в систему", isPresented: $showingAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }
    
    private func login() {
        isLoading = true
        
        // Имитируем процесс авторизации
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            // В локальном режиме любые данные валидны
            if !username.isEmpty && !password.isEmpty {
                isLoggedIn = true
                print("✅ Вход выполнен успешно (локальный режим)")
            } else {
                alertMessage = "Пожалуйста, заполните все поля"
                showingAlert = true
            }
            
            isLoading = false
        }
    }
}

#Preview {
    LoginView(isLoggedIn: .constant(false))
} 