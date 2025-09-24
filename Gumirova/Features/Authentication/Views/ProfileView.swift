import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var showingEditProfile = false
    @State private var showingSignOutAlert = false
    @State private var currentUser = ProfileUser(
        id: "demo-user",
        email: "demo@example.com",
        name: "Демо користувач",
        avatar: nil,
        role: "admin"
    )

    // Settings state
    @AppStorage("app_theme") private var selectedTheme: SettingsView.AppTheme = .system
    @AppStorage("notifications_enabled") private var notificationsEnabled = true
    @AppStorage("appointment_reminder_enabled") private var appointmentReminderEnabled = true
    @AppStorage("appointment_reminder_time") private var appointmentReminderTime = 60
    @AppStorage("stock_alerts_enabled") private var stockAlertsEnabled = true
    @AppStorage("birthday_notifications_enabled") private var birthdayNotificationsEnabled = true
    @AppStorage("daily_reports_enabled") private var dailyReportsEnabled = true
    @AppStorage("daily_reports_time") private var dailyReportsTime = "23:00"

    @StateObject private var backupService = BackupService.shared

    @State private var showingThemeSheet = false
    @State private var showingNotificationSheet = false
    @State private var showingBackupSheet = false
    @State private var showingBackupList = false
    @State private var showingProcedureInventory = false
    @State private var showingProcedureSettings = false
    @State private var showingCabinetSettings = false
    @State private var showingAppInfo = false
    @State private var confirmingPriceImport = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    profileHeader
                        .padding(.horizontal, 20)
                        .padding(.top, 20)

                    // Account
                    ProfileSectionView(title: "Налаштування акаунта") {
                        VStack(spacing: 0) {
                            ProfileRowView(
                                icon: "person.fill",
                                title: "Особисті дані",
                                subtitle: "Редагувати профіль"
                            ) {
                                showingEditProfile = true
                            }

                            Divider().padding(.leading, 50)

                            ProfileRowView(
                                icon: "lock.fill",
                                title: "Безпека",
                                subtitle: "Пароль та конфіденційність"
                            ) {
                                // TODO: connect when auth ready
                            }
                        }
                    }

                    // App preferences
                    ProfileSectionView(title: "Налаштування застосунку") {
                        VStack(spacing: 0) {
                            ProfileRowView(
                                icon: "paintbrush.fill",
                                title: "Тема оформлення",
                                subtitle: selectedTheme.displayName
                            ) {
                                showingThemeSheet = true
                            }

                            Divider().padding(.leading, 50)

                            ProfileRowView(
                                icon: "bell.fill",
                                title: "Сповіщення",
                                subtitle: notificationsEnabled ? "Увімкнено" : "Вимкнено"
                            ) {
                                showingNotificationSheet = true
                            }
                        }
                    }

                    // Data management
                    ProfileSectionView(title: "Керування даними") {
                        VStack(spacing: 0) {
                            ProfileRowView(
                                icon: "doc.on.doc.fill",
                                title: "Резервні копії",
                                subtitle: lastBackupSubtitle
                            ) {
                                showingBackupSheet = true
                            }

                            Divider().padding(.leading, 50)

                            ProfileRowView(
                                icon: "scissors",
                                title: "Услуги",
                                subtitle: "\(adminViewModel.procedureCategories.count) категорій"
                            ) {
                                showingProcedureSettings = true
                            }

                            Divider().padding(.leading, 50)

                            ProfileRowView(
                                icon: "cross.case.fill",
                                title: "Препарати",
                                subtitle: activeProceduresSubtitle
                            ) {
                                showingProcedureInventory = true
                            }

                            Divider().padding(.leading, 50)

                            ProfileRowView(
                                icon: "building.2",
                                title: "Кабінети",
                                subtitle: "\(adminViewModel.zones.count) адреси"
                            ) {
                                showingCabinetSettings = true
                            }

                            Divider().padding(.leading, 50)

                            ProfileRowView(
                                icon: "arrow.down.doc",
                                title: "Завантажити з прайсу",
                                subtitle: "Оновити услуги та препарати"
                            ) {
                                confirmingPriceImport = true
                            }
                        }
                    }

                    // Support
                    ProfileSectionView(title: "Підтримка") {
                        VStack(spacing: 0) {
                            ProfileRowView(
                                icon: "questionmark.circle.fill",
                                title: "Допомога",
                                subtitle: "FAQ та база знань"
                            ) {
                                // TODO: connect help center
                            }

                            Divider().padding(.leading, 50)

                            ProfileRowView(
                                icon: "headphones",
                                title: "Служба підтримки",
                                subtitle: "support@gumirova.app"
                            ) {
                                // TODO: connect mailto link
                            }
                        }
                    }

                    ProfileSectionView(title: "Про додаток") {
                        VStack(spacing: 0) {
                            ProfileRowView(
                                icon: "info.circle.fill",
                                title: "Інформація",
                                subtitle: appVersion
                            ) {
                                showingAppInfo = true
                            }
                        }
                    }

                    // Sign out
                    Button(action: { showingSignOutAlert = true }) {
                        Text("Вийти з акаунта")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(AppTheme.Colors.error)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppTheme.Colors.error.opacity(0.12))
                            .cornerRadius(AppTheme.CornerRadius.lg)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("Профіль")
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showingEditProfile) {
            EditProfileView(user: $currentUser)
        }
        .sheet(isPresented: $showingThemeSheet) {
            ThemeSelectionSheet(selectedTheme: $selectedTheme)
        }
        .sheet(isPresented: $showingNotificationSheet) {
            NotificationSettingsSheet(
                notificationsEnabled: $notificationsEnabled,
                appointmentReminderEnabled: $appointmentReminderEnabled,
                appointmentReminderTime: $appointmentReminderTime,
                stockAlertsEnabled: $stockAlertsEnabled,
                birthdayNotificationsEnabled: $birthdayNotificationsEnabled,
                dailyReportsEnabled: $dailyReportsEnabled,
                dailyReportsTime: $dailyReportsTime
            )
        }
        .sheet(isPresented: $showingBackupSheet) {
            BackupManagementSheet(
                backupService: backupService,
                showingBackupList: $showingBackupList
            )
        }
        .sheet(isPresented: $showingBackupList) {
            BackupListView(backupService: backupService)
        }
        .sheet(isPresented: $showingProcedureSettings) {
            ProcedureSettingsView()
                .environmentObject(adminViewModel)
        }
        .sheet(isPresented: $showingProcedureInventory) {
            ProcedureInventoryView()
                .environmentObject(adminViewModel)
        }
        .sheet(isPresented: $showingCabinetSettings) {
            CabinetSettingsView()
                .environmentObject(adminViewModel)
        }
        .sheet(isPresented: $showingAppInfo) {
            AppInfoSheet()
        }
        .alert("Імпорт з прайсу", isPresented: $confirmingPriceImport) {
            Button("Скасувати", role: .cancel) { }
            Button("Імпортувати", role: .destructive) {
                adminViewModel.loadDataFromPriceList()
            }
        } message: {
            Text("Усі поточні услуги та препарати будуть замінені даними з прайсу.")
        }
        .alert("Вийти з акаунта", isPresented: $showingSignOutAlert) {
            Button("Скасувати", role: .cancel) { }
            Button("Вийти", role: .destructive) {
                signOut()
            }
        } message: {
            Text("Ви впевнені, що хочете вийти?")
        }
    }

    private var profileHeader: some View {
        VStack(spacing: 16) {
            VStack(spacing: 12) {
                if let avatar = currentUser.avatar, let url = URL(string: avatar) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Image(systemName: "person.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .foregroundColor(.gray.opacity(0.4))
                    }
                    .frame(width: 100, height: 100)
                    .clipShape(Circle())
                } else {
                    Image(systemName: "person.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 100, height: 100)
                        .foregroundColor(.gray.opacity(0.35))
                }

                VStack(spacing: 6) {
                    Text(currentUser.name)
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(AppTheme.Colors.primaryText)

                    Text(currentUser.email)
                        .font(.subheadline)
                        .foregroundColor(AppTheme.Colors.secondaryText)

                    Label(currentUser.role.capitalized, systemImage: "crown.fill")
                        .font(.caption)
                        .foregroundColor(AppTheme.Colors.warning)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppTheme.Colors.warning.opacity(0.12))
                        .clipShape(Capsule())
                }

                Button(action: { showingEditProfile = true }) {
                    Text("Редагувати профіль")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(AppTheme.Colors.primary)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                        .background(AppTheme.Colors.primary.opacity(0.1))
                        .clipShape(Capsule())
                }
            }

        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.xl, style: .continuous)
                .fill(Color(UIColor.secondarySystemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.xl, style: .continuous)
                .strokeBorder(Color.white.opacity(0.16))
        )
    }

    private var lastBackupSubtitle: String {
        if backupService.backups.isEmpty {
            return "Немає резервних копій"
        }
        if let date = backupService.lastBackupDate {
            return "Остання: \(RelativeDateTimeFormatter().localizedString(for: date, relativeTo: Date()))"
        }
        return "Остання копія – невідомо"
    }

    private var activeProceduresSubtitle: String {
        let activeCount = adminViewModel.stockItems.filter { $0.isActive }.count
        return "\(activeCount) активних позицій"
    }

    private var appVersion: String {
        let bundle = Bundle.main
        let version = bundle.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = bundle.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Версія \(version) (\(build))"
    }

    private func signOut() {
        print("🚪 Вихід з акаунта (локальний режим)")
        // TODO: integrate with auth service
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
                .padding(.horizontal, 20)

            VStack(spacing: 0) {
                content
            }
            .background(Color(UIColor.systemBackground))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
        .padding(.horizontal, 20)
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
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(AppTheme.Colors.primary)
                    .frame(width: 24)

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

                Image(systemName: "chevron.right")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct ThemeSelectionSheet: View {
    @Binding var selectedTheme: SettingsView.AppTheme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List(SettingsView.AppTheme.allCases, id: \.self) { theme in
                HStack {
                    Image(systemName: theme.icon)
                        .foregroundColor(.blue)
                    Text(theme.displayName)
                    Spacer()
                    if theme == selectedTheme {
                        Image(systemName: "checkmark")
                            .foregroundColor(.blue)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    selectedTheme = theme
                    dismiss()
                }
            }
            .navigationTitle("Тема оформлення")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрити") { dismiss() }
                }
            }
        }
    }
}

private struct NotificationSettingsSheet: View {
    @Binding var notificationsEnabled: Bool
    @Binding var appointmentReminderEnabled: Bool
    @Binding var appointmentReminderTime: Int
    @Binding var stockAlertsEnabled: Bool
    @Binding var birthdayNotificationsEnabled: Bool
    @Binding var dailyReportsEnabled: Bool
    @Binding var dailyReportsTime: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                NotificationSettingsView(
                    notificationsEnabled: $notificationsEnabled,
                    appointmentReminderEnabled: $appointmentReminderEnabled,
                    appointmentReminderTime: $appointmentReminderTime,
                    stockAlertsEnabled: $stockAlertsEnabled,
                    birthdayNotificationsEnabled: $birthdayNotificationsEnabled,
                    dailyReportsEnabled: $dailyReportsEnabled,
                    dailyReportsTime: $dailyReportsTime
                )
                .padding()
            }
            .navigationTitle("Сповіщення")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }
}

private struct BackupManagementSheet: View {
    @ObservedObject var backupService: BackupService
    @Binding var showingBackupList: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                BackupSettingsContent(
                    backupService: backupService,
                    showingBackupList: $showingBackupList
                )
                .padding()
            }
            .navigationTitle("Резервні копії")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрити") { dismiss() }
                }
            }
        }
    }
}

private struct AppInfoSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                AppInfoView()
                    .padding()
            }
            .navigationTitle("Про додаток")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрити") { dismiss() }
                }
            }
        }
    }
}

private struct EditProfileView: View {
    @Binding var user: ProfileUser
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var email: String = ""
    @State private var isLoading = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Особисті дані")) {
                    TextField("Ім'я", text: $name)
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }

                Section(header: Text("Інформація")) {
                    HStack {
                        Text("Роль")
                        Spacer()
                        Text(user.role.capitalized)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Редагувати профіль")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") {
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
        .environmentObject(AdminViewModel())
}
