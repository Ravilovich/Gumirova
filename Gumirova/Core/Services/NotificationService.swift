import Foundation
import UserNotifications
import UIKit

// MARK: - Notification Models
enum NotificationType: String, CaseIterable, Codable {
    case appointmentReminder = "appointment_reminder"
    case stockAlert = "stock_alert"
    case birthdayReminder = "birthday_reminder"
    case dailyReport = "daily_report"
    
    var displayName: String {
        switch self {
        case .appointmentReminder:
            return "Нагадування про запис"
        case .stockAlert:
            return "Сповіщення про товари"
        case .birthdayReminder:
            return "Дні народження клієнтів"
        case .dailyReport:
            return "Щоденні звіти"
        }
    }
    
    var icon: String {
        switch self {
        case .appointmentReminder:
            return "calendar.badge.clock"
        case .stockAlert:
            return "exclamationmark.triangle"
        case .birthdayReminder:
            return "gift"
        case .dailyReport:
            return "chart.bar"
        }
    }
}

struct AppNotification: Identifiable, Codable {
    let id: UUID
    let type: NotificationType
    let title: String
    let body: String
    let scheduledDate: Date
    let isRepeating: Bool
    let data: [String: String]?
    
    init(type: NotificationType, title: String, body: String, scheduledDate: Date, isRepeating: Bool, data: [String: String]? = nil) {
        self.id = UUID()
        self.type = type
        self.title = title
        self.body = body
        self.scheduledDate = scheduledDate
        self.isRepeating = isRepeating
        self.data = data
    }
}

// MARK: - Notification Service
@MainActor
class NotificationService: ObservableObject {
    static let shared = NotificationService()
    
    @Published var isNotificationsEnabled = false
    @Published var pendingNotifications: [AppNotification] = []
    
    private let center = UNUserNotificationCenter.current()
    
    private init() {
        // 🔧 УБРАНО: async операции из init() для предотвращения краша
        // Инициализация будет происходить отдельно
    }
    
    // 🔧 НОВЫЙ МЕТОД: Безопасная инициализация после загрузки UI
    func initializeAsync() async {
        await checkNotificationPermissions()
        await loadPendingNotifications()
    }
    
    // MARK: - Permission Management
    func requestNotificationPermissions() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound, .provisional])
            isNotificationsEnabled = granted
            
            if granted {
                UIApplication.shared.registerForRemoteNotifications()
            }
            
            return granted
        } catch {
            print("Ошибка запроса разрешений на уведомления: \(error)")
            return false
        }
    }
    
    func checkNotificationPermissions() async {
        let settings = await center.notificationSettings()
        isNotificationsEnabled = settings.authorizationStatus == .authorized || 
                                settings.authorizationStatus == .provisional
    }
    
    // MARK: - Local Notifications
    func scheduleNotification(_ notification: AppNotification) async {
        guard isNotificationsEnabled else {
            print("Уведомления отключены")
            return
        }
        
        let content = UNMutableNotificationContent()
        content.title = notification.title
        content.body = notification.body
        content.sound = .default
        content.badge = 1
        content.userInfo = notification.data ?? [:]
        
        // Установка триггера
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], 
                                                        from: notification.scheduledDate),
            repeats: notification.isRepeating
        )
        
        let request = UNNotificationRequest(
            identifier: notification.id.uuidString,
            content: content,
            trigger: trigger
        )
        
        do {
            try await center.add(request)
            pendingNotifications.append(notification)
            print("Уведомление запланировано: \(notification.title)")
        } catch {
            print("Ошибка планирования уведомления: \(error)")
        }
    }
    
    func cancelNotification(with id: String) async {
        center.removePendingNotificationRequests(withIdentifiers: [id])
        pendingNotifications.removeAll { $0.id.uuidString == id }
        print("Уведомление отменено: \(id)")
    }
    
    func cancelAllNotifications() async {
        center.removeAllPendingNotificationRequests()
        pendingNotifications.removeAll()
        print("Все уведомления отменены")
    }
    
    // MARK: - Appointment Reminders
    func scheduleAppointmentReminder(
        clientName: String,
        procedureName: String,
        appointmentDate: Date,
        reminderMinutes: Int = 60
    ) async {
        let reminderDate = appointmentDate.addingTimeInterval(-TimeInterval(reminderMinutes * 60))
        
        // Проверяем, что время напоминания в будущем
        guard reminderDate > Date() else {
            print("Время напоминания уже прошло")
            return
        }
        
        let notification = AppNotification(
            type: .appointmentReminder,
            title: "Напоминание о записи",
            body: "Через \(reminderMinutes) мин. у вас запись: \(clientName) - \(procedureName)",
            scheduledDate: reminderDate,
            isRepeating: false,
            data: [
                "client_name": clientName,
                "procedure_name": procedureName,
                "appointment_date": ISO8601DateFormatter().string(from: appointmentDate)
            ]
        )
        
        await scheduleNotification(notification)
    }
    
    // MARK: - Stock Alerts
    func scheduleStockAlert(productName: String, currentStock: Int, minStock: Int) async {
        guard currentStock <= minStock else { return }
        
        let notification = AppNotification(
            type: .stockAlert,
            title: "Заканчивается товар",
            body: "\(productName): осталось \(currentStock) шт. (мин. \(minStock))",
            scheduledDate: Date().addingTimeInterval(5), // Сразу
            isRepeating: false,
            data: [
                "product_name": productName,
                "current_stock": "\(currentStock)",
                "min_stock": "\(minStock)"
            ]
        )
        
        await scheduleNotification(notification)
    }
    
    // MARK: - Client Birthday Reminders
    func scheduleClientBirthdayReminder(clientName: String, birthdayDate: Date) async {
        let calendar = Calendar.current
        
        // Найдем следующий день рождения
        let nextBirthday = calendar.nextDate(after: Date(),
                                           matching: Calendar.current.dateComponents([.month, .day], from: birthdayDate),
                                           matchingPolicy: .nextTime) ?? birthdayDate
        
        // Напоминание за день до дня рождения в 10:00
        let reminderDate = calendar.date(byAdding: .day, value: -1, to: nextBirthday) ?? nextBirthday
        let reminderTime = calendar.date(bySettingHour: 10, minute: 0, second: 0, of: reminderDate) ?? reminderDate
        
        let notification = AppNotification(
            type: .birthdayReminder,
            title: "День рождения клиента",
            body: "Завтра день рождения у \(clientName)! Не забудьте поздравить 🎉",
            scheduledDate: reminderTime,
            isRepeating: true,
            data: [
                "client_name": clientName,
                "birthday_date": ISO8601DateFormatter().string(from: birthdayDate)
            ]
        )
        
        await scheduleNotification(notification)
    }
    
    // MARK: - Daily Reports
    func scheduleDailyReport(hour: Int = 20, minute: Int = 0) async {
        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute
        
        let notification = AppNotification(
            type: .dailyReport,
            title: "Ежедневный отчет",
            body: "Посмотрите статистику за сегодня и подготовьтесь к завтрашнему дню",
            scheduledDate: Calendar.current.nextDate(after: Date(), matching: dateComponents, matchingPolicy: .nextTime) ?? Date(),
            isRepeating: true,
            data: ["report_type": "daily"]
        )
        
        await scheduleNotification(notification)
    }
    
    // MARK: - Data Management
    private func loadPendingNotifications() async {
        let requests = await center.pendingNotificationRequests()
        
        // Здесь можно загрузить сохраненные уведомления из CoreData или UserDefaults
        // Пока используем пустой массив
        pendingNotifications = []
        
        print("Загружено \(requests.count) запланированных уведомлений")
    }
    
    func getPendingNotificationCount() async -> Int {
        let requests = await center.pendingNotificationRequests()
        return requests.count
    }
    
    // MARK: - Remote Notifications
    func handleRemoteNotification(_ userInfo: [AnyHashable: Any]) {
        print("Получено удаленное уведомление: \(userInfo)")
        
        // Обработка удаленного уведомления
        if let type = userInfo["type"] as? String,
           let notificationType = NotificationType(rawValue: type) {
            
            switch notificationType {
            case .appointmentReminder:
                // Обновить список записей
                NotificationCenter.default.post(name: .refreshAppointments, object: nil)
            case .stockAlert:
                // Обновить данные склада
                NotificationCenter.default.post(name: .refreshStock, object: nil)
            case .birthdayReminder:
                // Показать поздравление
                NotificationCenter.default.post(name: .showBirthdayAlert, object: userInfo)
            case .dailyReport:
                // Обновить аналитику
                NotificationCenter.default.post(name: .refreshAnalytics, object: nil)
            }
        }
    }
}

// MARK: - Notification Names
extension Notification.Name {
    static let refreshAppointments = Notification.Name("refreshAppointments")
    static let refreshStock = Notification.Name("refreshStock")
    static let showBirthdayAlert = Notification.Name("showBirthdayAlert")
    static let refreshAnalytics = Notification.Name("refreshAnalytics")
    
    // Existing notifications
    static let dataCleared = Notification.Name("dataCleared")
    static let dataRestored = Notification.Name("dataRestored")
    static let clientsDataChanged = Notification.Name("clientsDataChanged")
    static let appointmentsDataChanged = Notification.Name("appointmentsDataChanged")
    static let stockDataChanged = Notification.Name("stockDataChanged")
    static let procedureCategoriesDataChanged = Notification.Name("procedureCategoriesDataChanged")
    
    // New sync notifications
    static let syncStarted = Notification.Name("syncStarted")
    static let syncCompleted = Notification.Name("syncCompleted")
    static let syncFailed = Notification.Name("syncFailed")
    static let networkStatusChanged = Notification.Name("networkStatusChanged")
    static let pendingChangesUpdated = Notification.Name("pendingChangesUpdated")
    
    // Auth notifications
    static let userDidSignIn = Notification.Name("userDidSignIn")
    static let userDidSignOut = Notification.Name("userDidSignOut")
    static let authStateChanged = Notification.Name("authStateChanged")
    
    // Error notifications
    static let dataServiceError = Notification.Name("dataServiceError")
    static let syncError = Notification.Name("syncError")
}

// MARK: - Convenience Extensions
extension Calendar {
    func nextDate(after date: Date, matching components: DateComponents, matchingPolicy: MatchingPolicy) -> Date? {
        return self.nextDate(after: date, matching: components, matchingPolicy: matchingPolicy, repeatedTimePolicy: .first, direction: .forward)
    }
} 