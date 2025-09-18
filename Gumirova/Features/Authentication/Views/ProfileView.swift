import SwiftUI

struct ProfileView: View {
    @State private var showingEditProfile = false
    @State private var showingSignOutAlert = false
    @State private var currentUser = ProfileUser(
        id: "demo-user",
        email: "demo@example.com",
        name: "Демо пользователь",
        avatar: nil,
        role: "admin"
    )
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Profile Header
                    VStack(spacing: 15) {
                        // Avatar
                        if let avatar = currentUser.avatar {
                            AsyncImage(url: URL(string: avatar)) { image in
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Image(systemName: "person.circle.fill")
                                    .font(.system(size: 80))
                                    .foregroundColor(.gray)
                            }
                            .frame(width: 100, height: 100)
                            .clipShape(Circle())
                        } else {
                            Image(systemName: "person.circle.fill")
                                .font(.system(size: 80))
                                .foregroundColor(.gray)
                        }
                        
                        // Name and Email
                        VStack(spacing: 5) {
                            Text(currentUser.name)
                                .font(.title2)
                                .fontWeight(.semibold)
                            
                            Text(currentUser.email)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            // Role Badge
                            HStack {
                                Image(systemName: "crown.fill")
                                    .foregroundColor(AppTheme.Colors.warning)
                                Text(currentUser.role.capitalized)
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(AppTheme.Colors.warning.opacity(0.1))
                            .cornerRadius(12)
                        }
                        
                        // Edit Profile Button
                        Button(action: {
                            showingEditProfile = true
                        }) {
                            Text("Редактировать профиль")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.blue)
                        }
                    }
                    .padding(.top, 20)
                    
                    // Profile Options
                    VStack(spacing: 0) {
                        // Account Settings
                        ProfileSectionView(title: "Настройки аккаунта") {
                            VStack(spacing: 0) {
                                ProfileRowView(
                                    icon: "person.fill",
                                    title: "Личные данные",
                                    subtitle: "Управление профилем"
                                ) {
                                    showingEditProfile = true
                                }
                                
                                Divider()
                                    .padding(.leading, 50)
                                
                                ProfileRowView(
                                    icon: "bell.fill",
                                    title: "Уведомления",
                                    subtitle: "Настройка уведомлений"
                                ) {
                                    // Action for notifications
                                }
                                
                                Divider()
                                    .padding(.leading, 50)
                                
                                ProfileRowView(
                                    icon: "lock.fill",
                                    title: "Безопасность",
                                    subtitle: "Пароль и конфиденциальность"
                                ) {
                                    // Action for security
                                }
                            }
                        }
                        
                        // App Settings
                        ProfileSectionView(title: "Настройки приложения") {
                            VStack(spacing: 0) {
                        ProfileRowView(
                                    icon: "paintbrush.fill",
                                    title: "Тема",
                                    subtitle: "Оформление приложения"
                        ) {
                                    // Action for theme
                                }
                                
                                Divider()
                                    .padding(.leading, 50)
                                
                                ProfileRowView(
                                    icon: "globe",
                                    title: "Язык",
                                    subtitle: "Русский"
                                ) {
                                    // Action for language
                                }
                                
                                Divider()
                                    .padding(.leading, 50)
                                
                        ProfileRowView(
                                    icon: "icloud.fill",
                                    title: "Синхронизация",
                            subtitle: "Локальный режим"
                                ) {
                                    // Action for sync
                                }
                            }
                        }
                        
                        // Support & Info
                        ProfileSectionView(title: "Поддержка") {
                            VStack(spacing: 0) {
                                ProfileRowView(
                                    icon: "questionmark.circle.fill",
                                    title: "Помощь",
                                    subtitle: "FAQ и поддержка"
                                ) {
                                    // Action for help
                                }
                                
                                Divider()
                                    .padding(.leading, 50)
                                
                                ProfileRowView(
                                    icon: "info.circle.fill",
                                    title: "О приложении",
                                    subtitle: "Версия 1.0"
                                ) {
                                    // Action for about
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    
                    // Sign Out Button
                    Button(action: {
                        showingSignOutAlert = true
                    }) {
                        Text("Выйти из аккаунта")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(AppTheme.Colors.error)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppTheme.Colors.error.opacity(0.1))
                            .cornerRadius(12)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    
                    Spacer(minLength: 20)
                }
            }
            .navigationTitle("Профиль")
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showingEditProfile) {
            EditProfileView(user: $currentUser)
        }
        .alert("Выход из аккаунта", isPresented: $showingSignOutAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Выйти", role: .destructive) {
                signOut()
            }
        } message: {
            Text("Вы уверены, что хотите выйти из аккаунта?")
        }
    }
    
    private func signOut() {
        print("🚪 Выход из аккаунта (локальный режим)")
        // В локальном режиме просто показываем сообщение
        // Реальный выход будет обрабатываться в родительском представлении
    }
}

struct ProfileSectionView<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
                .padding(.horizontal, 16)
            
            VStack(spacing: 0) {
                content
            }
            .background(Color(UIColor.systemBackground))
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        }
        .padding(.bottom, 20)
    }
}

struct ProfileRowView: View {
    let icon: String
    let title: String
    let subtitle: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                // Icon
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(.blue)
                    .frame(width: 24, height: 24)
                
                // Content
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Arrow
                Image(systemName: "chevron.right")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct EditProfileView: View {
    @Binding var user: ProfileUser
    @Environment(\.dismiss) private var dismiss
    
    @State private var name: String = ""
    @State private var email: String = ""
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Личные данные")) {
                    TextField("Имя", text: $name)
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
                
                Section(header: Text("Информация")) {
                    HStack {
                        Text("Роль")
                        Spacer()
                        Text(user.role.capitalized)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Редактировать профиль")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        saveProfile()
                    }
                    .disabled(isLoading)
                }
            }
        }
        .onAppear {
            name = user.name
            email = user.email
        }
    }
    
    private func saveProfile() {
        isLoading = true
        
        // Имитируем сохранение
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            user.name = name
            user.email = email
            
            isLoading = false
            dismiss()
        }
    }
}

struct ProfileUser {
    let id: String
    var email: String
    var name: String
    let avatar: String?
    let role: String
}

#Preview {
    ProfileView()
} 