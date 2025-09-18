//
//  Constants.swift
//  Gumirova
//
//  Created by Architecture Team on 2024.
//

import Foundation

// MARK: - App Constants
enum Constants {
    
    // MARK: - App Info
    enum App {
        static let name = "Gumirova"
        static let version = "2.0"
        static let buildNumber = "1"
        static let bundleIdentifier = "com.gumirova.app"
    }
    
    // MARK: - API Configuration
    enum API {
        static let timeout: TimeInterval = 30
        static let retryCount = 3
        static let pageSize = 20
        static let maxImageSize = 5 * 1024 * 1024 // 5MB
    }
    
    // MARK: - User Defaults Keys
    enum UserDefaultsKeys {
        static let isFirstLaunch = "isFirstLaunch"
        static let selectedTheme = "selectedTheme"
        static let dataStructureVersion = "dataStructureVersion"
        static let notificationSettings = "notificationSettings"
        static let lastSyncTimestamp = "lastSyncTimestamp"
        static let isOfflineModeEnabled = "isOfflineModeEnabled"
        static let clientsSortOrder = "clientsSortOrder"
        static let appointmentViewMode = "appointmentViewMode"
    }
    
    // MARK: - Notification Names
    enum Notifications {
        static let dataDidSync = "dataDidSync"
        static let clientWasAdded = "clientWasAdded"
        static let clientWasUpdated = "clientWasUpdated"
        static let appointmentWasAdded = "appointmentWasAdded"
        static let stockItemLowQuantity = "stockItemLowQuantity"
        static let offlineModeChanged = "offlineModeChanged"
        static let refreshAppointments = "refreshAppointments"
        static let refreshClients = "refreshClients"
        static let refreshStock = "refreshStock"
    }
    
    // MARK: - UI Constants
    enum UI {
        static let animationDuration: Double = 0.3
        static let cornerRadius: CGFloat = 12
        static let shadowRadius: CGFloat = 4
        static let borderWidth: CGFloat = 1
        static let standardPadding: CGFloat = 16
        static let tabBarHeight: CGFloat = 80
        static let navigationBarHeight: CGFloat = 44
        
        // List Constants
        static let listRowHeight: CGFloat = 60
        static let listSectionSpacing: CGFloat = 20
        static let searchBarHeight: CGFloat = 36
        
        // Form Constants
        static let textFieldHeight: CGFloat = 44
        static let buttonHeight: CGFloat = 44
        static let switchHeight: CGFloat = 32
    }
    
    // MARK: - Validation Rules
    enum Validation {
        static let minPasswordLength = 6
        static let maxPasswordLength = 128
        static let maxNameLength = 50
        static let maxPhoneLength = 20
        static let maxEmailLength = 100
        static let maxNoteLength = 500
        static let maxAddressLength = 200
        
        // Business Rules
        static let minAppointmentDuration = 15 // minutes
        static let maxAppointmentDuration = 480 // 8 hours
        static let minProcedurePrice: Double = 0
        static let maxProcedurePrice: Double = 100000
        static let minStockQuantity = 0
        static let maxStockQuantity = 10000
    }
    
    // MARK: - File & Storage
    enum Storage {
        static let documentsDirectory = "Documents"
        static let backupDirectory = "Backups"
        static let imagesDirectory = "Images"
        static let tempDirectory = "Temp"
        
        // File Extensions
        static let backupFileExtension = "json"
        static let imageFileExtension = "jpg"
        static let logFileExtension = "log"
        
        // Limits
        static let maxBackupCount = 10
        static let maxImageCacheSize = 100 * 1024 * 1024 // 100MB
        static let maxLogFileSize = 10 * 1024 * 1024 // 10MB
    }
    
    // MARK: - Business Logic
    enum Business {
        // Default values
        static let defaultProcedureDuration = 60 // minutes
        static let defaultReminderAdvance = 24 // hours
        static let workingHoursStart = 9 // 9 AM
        static let workingHoursEnd = 18 // 6 PM
        
        // Notification timing
        static let appointmentReminderHours = [24, 2] // hours before
        static let stockLowThreshold = 5 // items
        static let birthdayReminderDays = 7 // days before
        
        // Sync settings
        static let syncIntervalMinutes = 15
        static let maxSyncRetries = 3
        static let conflictResolutionStrategy = "server_wins"
    }
    
    // MARK: - Security
    enum Security {
        static let sessionTimeoutMinutes = 30
        static let maxLoginAttempts = 5
        static let lockoutDurationMinutes = 15
        static let tokenRefreshThresholdMinutes = 5
        
        // Biometric
        static let biometricPrompt = "Войдите в приложение"
        static let biometricFallbackTitle = "Использовать пароль"
    }
    
    // MARK: - Error Messages
    enum ErrorMessages {
        static let networkUnavailable = "Отсутствует подключение к интернету"
        static let invalidCredentials = "Неверные данные для входа"
        static let sessionExpired = "Сессия истекла, войдите заново"
        static let serverError = "Ошибка сервера, попробуйте позже"
        static let dataCorrupted = "Данные повреждены"
        static let permissionDenied = "Доступ запрещен"
        static let operationCancelled = "Операция отменена"
        static let validationFailed = "Проверьте правильность введенных данных"
    }
    
    // MARK: - Success Messages
    enum SuccessMessages {
        static let dataSaved = "Данные сохранены"
        static let clientAdded = "Клиент добавлен"
        static let appointmentScheduled = "Запись создана"
        static let passwordChanged = "Пароль изменен"
        static let backupCreated = "Резервная копия создана"
        static let dataRestored = "Данные восстановлены"
        static let syncCompleted = "Синхронизация завершена"
    }
    
    // MARK: - Demo Data
    enum DemoData {
        static let isEnabled = false // Set to true for demo mode
        static let demoUserEmail = "demo@gumirova.com"
        static let demoPassword = "demo123"
        static let clientCount = 10
        static let appointmentCount = 20
        static let stockItemCount = 15
    }
    
    // MARK: - URLs
    enum URLs {
        static let privacyPolicy = "https://gumirova.com/privacy"
        static let termsOfService = "https://gumirova.com/terms"
        static let support = "https://gumirova.com/support"
        static let appStore = "https://apps.apple.com/app/gumirova"
        static let website = "https://gumirova.com"
    }
}

// MARK: - Feature Flags
enum FeatureFlags {
    static let enableBiometricAuth = true
    static let enableOfflineMode = true
    static let enablePushNotifications = true
    static let enableAnalytics = true
    static let enableCloudSync = true
    static let enableBackupRestore = true
    static let enableDarkMode = true
    static let enableAutoSave = true
}

// MARK: - Environment Variables
enum AppEnvironment {
    static var isDebug: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }
    
    static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }
    
    static var isTestMode: Bool {
        return ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
} 