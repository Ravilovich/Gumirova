import SwiftUI

struct ForgotPasswordView: View {
    @State private var email: String = ""
    @State private var isLoading = false
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "key.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.blue)
                    
                    Text("Забыли пароль?")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Введите ваш email для восстановления пароля")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 50)
                
                // Email field
                VStack(spacing: 15) {
                    TextField("Email", text: $email)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
                .padding(.horizontal, 20)
                
                // Send button
                Button(action: sendResetLink) {
                    HStack {
                        if isLoading {
                            SwiftUI.ProgressView()
                                .scaleEffect(0.8)
                                .foregroundColor(.white)
                        }
                        
                        Text("Отправить ссылку")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .disabled(isLoading || email.isEmpty)
                .padding(.horizontal, 20)
                .padding(.top, 20)
                
                Spacer()
                
                // Demo mode info
                VStack(spacing: 10) {
                    Text("Демо-режим")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text("В демо-режиме восстановление пароля недоступно")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.bottom, 30)
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Назад") {
                        dismiss()
                    }
                }
            }
        }
        .alert("Восстановление пароля", isPresented: $showingAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }
    
    private func sendResetLink() {
        guard !email.isEmpty else {
            alertMessage = "Пожалуйста, введите email"
            showingAlert = true
            return
        }
        
        isLoading = true
        
        // Имитируем отправку ссылки для восстановления
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            // В локальном режиме показываем информационное сообщение
            alertMessage = "В демо-режиме восстановление пароля недоступно. Используйте любые данные для входа."
            showingAlert = true
            
            isLoading = false
            
            // Возвращаемся к экрану входа
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                dismiss()
            }
        }
    }
}

#Preview {
    ForgotPasswordView()
} 