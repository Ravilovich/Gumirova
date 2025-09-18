//
//  GumirovaApp.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI
import UserNotifications

@main
struct GumirovaApp: App {
    @StateObject private var clientsViewModel = ClientsViewModel()
    @StateObject private var adminViewModel = AdminViewModel()
    @StateObject private var notificationService = NotificationService.shared
    @StateObject private var backupService = BackupService.shared
    @State private var isLoggedIn = true // Для локального режима всегда авторизован
    @AppStorage("selectedTheme") private var selectedTheme: String = "auto"
    
    init() {
        // Очищаем старые данные при изменении структуры
        clearOldDataIfNeeded()
        
        // Настройка обработки уведомлений
        setupNotificationHandling()
    }
    
    private var colorScheme: ColorScheme? {
        switch selectedTheme {
        case "light":
            return .light
        case "dark":
            return .dark
        default:
            return nil // Автоматический режим
        }
    }
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(clientsViewModel)
                .environmentObject(adminViewModel)
                .environmentObject(notificationService)
                .environmentObject(backupService)
                .preferredColorScheme(colorScheme)
                .onAppear {
                    // Инициализируем только локальные сервисы
                    Task {
                        print("🚀 Инициализация локальных сервисов...")
                        
                        // Инициализируем NotificationService
                        await notificationService.initializeAsync()
                        let _ = await notificationService.requestNotificationPermissions()
                        
                        print("✅ Инициализация сервисов завершена")
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    // Обновляем статус разрешений при активации приложения
                    Task {
                        await notificationService.checkNotificationPermissions()
                    }
                }
        }
    }
    
    private func setupNotificationHandling() {
        // Настраиваем делегат для обработки уведомлений
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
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

// MARK: - Notification Delegate
class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()
    
    private override init() {}
    
    // Обработка уведомлений когда приложение в фоне
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        
        // Показываем уведомление даже когда приложение активно
        completionHandler([.banner, .sound, .badge])
    }
    
    // Обработка нажатий на уведомления
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        
        let userInfo = response.notification.request.content.userInfo
        
        // Обрабатываем действие в зависимости от типа уведомления
        if let typeString = userInfo["type"] as? String,
           let type = NotificationType(rawValue: typeString) {
            
            switch type {
            case .appointmentReminder:
                // Перейти к записям
                DispatchQueue.main.async {
                    // Обновить интерфейс записей
                    NotificationCenter.default.post(name: .refreshAppointments, object: nil)
                }
                
            case .birthdayReminder:
                // Открыть карточку клиента
                if userInfo["client_name"] is String {
                    DispatchQueue.main.async {
                        // Показать поздравление
                        NotificationCenter.default.post(name: .showBirthdayAlert, object: userInfo)
                    }
                }
                
            case .stockAlert:
                // Обновить данные склада
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .refreshStock, object: nil)
                }
                
            case .dailyReport:
                // Открыть аналитику
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .openAnalytics, object: nil)
                }
            }
        }
        
        completionHandler()
    }
    
    // Обработка регистрации для удаленных уведомлений
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let tokenString = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        print("📱 Device token: \(tokenString)")
    }
    
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("❌ Failed to register for remote notifications: \(error)")
    }
    
    // Обработка удаленных уведомлений
    @MainActor
    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        
        NotificationService.shared.handleRemoteNotification(userInfo)
        completionHandler(.newData)
    }
}

// MARK: - Notification Names
extension Notification.Name {
    static let openAppointments = Notification.Name("openAppointments")
    static let openStock = Notification.Name("openStock")
    static let openClients = Notification.Name("openClients")
    static let openAnalytics = Notification.Name("openAnalytics")
}
