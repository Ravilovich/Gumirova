//
//  GumirovaApp.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI

@main
struct GumirovaApp: App {
    @StateObject private var clientsViewModel = ClientsViewModel()
    @StateObject private var adminViewModel = AdminViewModel()
    @State private var isLoggedIn = false // Состояние авторизации
    
    init() {
        // Очищаем старые данные при изменении структуры
        clearOldDataIfNeeded()
    }
    
    var body: some Scene {
        WindowGroup {
            if isLoggedIn {
                MainTabView()
                    .environmentObject(clientsViewModel)
                    .environmentObject(adminViewModel)
            } else {
                LoginView(isLoggedIn: $isLoggedIn)
            }
        }
    }
    
    private func clearOldDataIfNeeded() {
        // Проверяем версию структуры данных
        let currentVersion = "2.0" // Увеличиваем версию при изменении структуры
        let savedVersion = UserDefaults.standard.string(forKey: "dataStructureVersion") ?? "1.0"
        
        if savedVersion != currentVersion {
            // Очищаем старые данные
            UserDefaults.standard.removeObject(forKey: "appointments")
            UserDefaults.standard.set(currentVersion, forKey: "dataStructureVersion")
            print("Очищены старые данные записей. Обновлена версия до \(currentVersion)")
        }
    }
}

// Заглушка для LoginView
struct LoginView: View {
    @Binding var isLoggedIn: Bool
    @State private var email = ""
    @State private var password = ""
    @State private var showError = false
    @State private var showRegister = false
    @State private var showReset = false
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            Text("Вхід")
                .font(.largeTitle).fontWeight(.bold)
            VStack(spacing: 16) {
                TextField("Email", text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                SecureField("Пароль", text: $password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                HStack {
                    Button("Забули пароль?") { showReset = true }
                        .font(.caption)
                        .foregroundColor(.blue)
                        .padding(.top, 2)
                    Spacer()
                }
            }
            Button(action: {
                // Примитивная проверка (заглушка)
                if !email.isEmpty && !password.isEmpty {
                    isLoggedIn = true
                } else {
                    showError = true
                }
            }) {
                Text("Увійти")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .padding(.top)
            if showError {
                Text("Введіть email та пароль")
                    .foregroundColor(.red)
            }
            HStack {
                Text("Ще не маєте акаунта?")
                    .font(.caption)
                Button("Зареєструватися") { showRegister = true }
                    .font(.caption)
                    .foregroundColor(.blue)
            }
            Divider().padding(.vertical, 8)
            VStack(spacing: 12) {
                Button(action: { /* TODO: Google Sign In */ }) {
                    HStack {
                        Image(systemName: "globe")
                        Text("Увійти через Google")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                }
                SignInWithAppleButton(action: { /* TODO: Apple Sign In */ })
                    .frame(height: 44)
            }
            Spacer()
        }
        .padding()
        .sheet(isPresented: $showRegister) {
            RegisterView(isPresented: $showRegister, isLoggedIn: $isLoggedIn)
        }
        .sheet(isPresented: $showReset) {
            ResetPasswordView(isPresented: $showReset)
        }
    }
}

// Заглушка для регистрации
struct RegisterView: View {
    @Binding var isPresented: Bool
    @Binding var isLoggedIn: Bool
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showError = false
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                Text("Реєстрація")
                    .font(.title).fontWeight(.bold)
                TextField("Email", text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                SecureField("Пароль", text: $password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                SecureField("Підтвердіть пароль", text: $confirmPassword)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                if showError {
                    Text("Всі поля обов'язкові, паролі мають співпадати")
                        .foregroundColor(.red)
                }
                Button("Зареєструватися") {
                    if !email.isEmpty && !password.isEmpty && password == confirmPassword {
                        isLoggedIn = true
                        isPresented = false
                    } else {
                        showError = true
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
                Spacer()
            }
            .padding()
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { isPresented = false }
                }
            }
        }
    }
}

// Заглушка для восстановления пароля
struct ResetPasswordView: View {
    @Binding var isPresented: Bool
    @State private var email = ""
    @State private var showSent = false
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                Text("Відновлення пароля")
                    .font(.title2).fontWeight(.bold)
                TextField("Email", text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                if showSent {
                    Text("Інструкція надіслана на email")
                        .foregroundColor(.green)
                }
                Button("Відновити") {
                    if !email.isEmpty {
                        showSent = true
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
                Spacer()
            }
            .padding()
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { isPresented = false }
                }
            }
        }
    }
}

// Кнопка Apple Sign In (заглушка)
struct SignInWithAppleButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "applelogo")
                Text("Увійти через Apple")
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.black)
            .foregroundColor(.white)
            .cornerRadius(10)
        }
    }
}
