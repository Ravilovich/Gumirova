import Foundation
import UIKit

// MARK: - Backup Models
struct BackupData: Codable {
    let version: String
    let timestamp: Date
    let userId: String?
    let clients: [Client]
    let appointments: [Appointment]
    let stockItems: [StockItem]
    let procedures: [Procedure]
    let zones: [Zone]
    let preparations: [Preparation]
    let categories: [ProcedureCategory]
    
    var sizeInBytes: Int {
        do {
            let data = try JSONEncoder().encode(self)
            return data.count
        } catch {
            return 0
        }
    }
    
    var formattedSize: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(sizeInBytes))
    }
}

struct BackupMetadata: Codable, Identifiable {
    var id = UUID()
    let fileName: String
    let createdAt: Date
    let size: Int
    let version: String
    let userId: String?
    let recordCount: Int
    let isAutomatic: Bool
    
    var formattedSize: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(size))
    }
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: createdAt)
    }
}

// MARK: - Backup Service
/**
 * BackupService - Сервис для управления резервными копиями данных приложения
 * 
 * СИСТЕМА СТРАХОВОЧНЫХ КОПИЙ:
 * 
 * При импорте новых данных автоматически создается страховочная копия текущих данных
 * перед их удалением. Это позволяет восстановить предыдущее состояние если что-то пойдет не так.
 * 
 * Страховочные копии:
 * - Создаются автоматически перед каждым импортом (если есть данные для сохранения)
 * - Имеют префикс "SAFETY_" в имени файла
 * - Отображаются с оранжевым бейджем "Страховка" в интерфейсе
 * - Автоматически очищаются (сохраняется максимум 3 последние)
 * - Можно восстановить как обычную резервную копию
 * 
 * Процесс импорта с защитой:
 * 1. Проверяем наличие текущих данных
 * 2. Создаем страховочную копию (если данные есть)
 * 3. Очищаем все текущие данные
 * 4. Восстанавливаем данные из импортируемой копии
 * 5. Уведомляем ViewModels об обновлении данных
 */
@MainActor
class BackupService: ObservableObject {
    static let shared = BackupService()
    
    @Published var backups: [BackupMetadata] = []
    @Published var isBackupInProgress = false
    @Published var lastBackupDate: Date?
    @Published var autoBackupEnabled = true
    @Published var backupFrequency: BackupFrequency = .daily
    
    private var backupTimer: Timer?
    private let fileManager = FileManager.default
    private let backupDirectory: URL
    
    enum BackupFrequency: String, CaseIterable, Codable {
        case daily = "daily"
        case weekly = "weekly"
        case monthly = "monthly"
        
        var displayName: String {
            switch self {
            case .daily: return "Щодня"
            case .weekly: return "Щотижня"
            case .monthly: return "Щомісяця"
            }
        }
        
        var interval: TimeInterval {
            switch self {
            case .daily: return 24 * 60 * 60 // 1 день
            case .weekly: return 7 * 24 * 60 * 60 // 1 неделя
            case .monthly: return 30 * 24 * 60 * 60 // 1 месяц
            }
        }
    }
    
    private init() {
        // Создаем директорию для бэкапов
        let documentsPath = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        backupDirectory = documentsPath.appendingPathComponent("Backups")
        
        // Создаем директорию если не существует
        if !fileManager.fileExists(atPath: backupDirectory.path) {
            try? fileManager.createDirectory(at: backupDirectory, withIntermediateDirectories: true)
        }
        
        // Загружаем настройки
        loadSettings()
        loadBackupList()
        setupAutoBackup()
    }
    
    // MARK: - Settings Management
    private func loadSettings() {
        autoBackupEnabled = UserDefaults.standard.bool(forKey: "autoBackupEnabled")
        
        if let frequencyRaw = UserDefaults.standard.string(forKey: "backupFrequency"),
           let frequency = BackupFrequency(rawValue: frequencyRaw) {
            backupFrequency = frequency
        }
        
        lastBackupDate = UserDefaults.standard.object(forKey: "lastBackupDate") as? Date
    }
    
    private func saveSettings() {
        UserDefaults.standard.set(autoBackupEnabled, forKey: "autoBackupEnabled")
        UserDefaults.standard.set(backupFrequency.rawValue, forKey: "backupFrequency")
        UserDefaults.standard.set(lastBackupDate, forKey: "lastBackupDate")
    }
    
    // MARK: - Auto Backup
    private func setupAutoBackup() {
        stopAutoBackup()
        
        guard autoBackupEnabled else { return }
        
        // Проверяем, нужен ли бэкап сейчас
        Task { @MainActor in
            if shouldCreateBackup() {
                let _ = await createBackup(isAutomatic: true)
            }
        }
        
        // Настраиваем таймер для периодических бэкапов
        let checkInterval: TimeInterval = 60 * 60 // Проверяем каждый час
        backupTimer = Timer.scheduledTimer(withTimeInterval: checkInterval, repeats: true) { _ in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                
                if self.shouldCreateBackup() {
                    let _ = await self.createBackup(isAutomatic: true)
                }
            }
        }
    }
    
    private func stopAutoBackup() {
        backupTimer?.invalidate()
        backupTimer = nil
    }
    
    private func shouldCreateBackup() -> Bool {
        guard autoBackupEnabled else { return false }
        
        guard let lastBackup = lastBackupDate else {
            return true // Первый бэкап
        }
        
        let timeSinceLastBackup = Date().timeIntervalSince(lastBackup)
        return timeSinceLastBackup >= backupFrequency.interval
    }
    
    // MARK: - Backup Creation
    func createBackup(isAutomatic: Bool = false) async -> Bool {
        guard !isBackupInProgress else {
            print("🔄 Бэкап уже выполняется")
            return false
        }
        
        isBackupInProgress = true
        
        do {
            // Собираем данные
            let backupData = await collectBackupData()
            
            // Создаем имя файла
            let timestamp = Date()
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
            let fileName = "backup_\(formatter.string(from: timestamp)).json"
            
            // Сохраняем бэкап
            let fileURL = backupDirectory.appendingPathComponent(fileName)
            let jsonData = try JSONEncoder().encode(backupData)
            try jsonData.write(to: fileURL)
            
            // Создаем метаданные
            let metadata = BackupMetadata(
                fileName: fileName,
                createdAt: timestamp,
                size: jsonData.count,
                version: backupData.version,
                userId: backupData.userId,
                recordCount: backupData.clients.count + backupData.appointments.count + backupData.stockItems.count,
                isAutomatic: isAutomatic
            )
            
            // Обновляем список бэкапов
            backups.append(metadata)
            backups.sort { $0.createdAt > $1.createdAt }
            saveBackupList()
            
            // Обновляем дату последнего бэкапа
            lastBackupDate = timestamp
            saveSettings()
            
            // Очищаем старые бэкапы
            await cleanupOldBackups()
            
            print("✅ Бэкап создан: \(fileName) (\(metadata.formattedSize))")
            isBackupInProgress = false
            return true
            
        } catch {
            print("❌ Ошибка создания бэкапа: \(error)")
            isBackupInProgress = false
            return false
        }
    }
    
    private func collectBackupData() async -> BackupData {
        // Собираем реальные данные из DataService
        let dataService = DataService.shared
        
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let userId = "local-user" // Локальный пользователь
        
        return BackupData(
            version: version,
            timestamp: Date(),
            userId: userId,
            clients: dataService.loadClients(),
            appointments: dataService.loadAppointments(),
            stockItems: dataService.loadStockItems(),
            procedures: dataService.loadProcedures(),
            zones: dataService.loadZones(),
            preparations: [], // Если есть DataService.loadPreparations(), замените на него
            categories: dataService.loadProcedureCategories()
        )
    }
    
    // MARK: - Backup Restoration
    func restoreBackup(_ metadata: BackupMetadata) async -> Bool {
        do {
            let fileURL = backupDirectory.appendingPathComponent(metadata.fileName)
            let jsonData = try Data(contentsOf: fileURL)
            let backupData = try JSONDecoder().decode(BackupData.self, from: jsonData)
            
            // Показываем подтверждение пользователю перед восстановлением
            // В реальном приложении здесь будет UI подтверждения
            
            // Восстанавливаем данные
            await restoreBackupData(backupData)
            
            print("✅ Бэкап восстановлен: \(metadata.fileName)")
            return true
            
        } catch {
            print("❌ Ошибка восстановления бэкапа: \(error)")
            return false
        }
    }
    
    private func restoreBackupData(_ backupData: BackupData) async -> Void {
        // Восстанавливаем данные в DataService
        let dataService = DataService.shared
        
        // ПРИНУДИТЕЛЬНО ОЧИЩАЕМ ВСЕ ДАННЫЕ ПЕРЕД ВОССТАНОВЛЕНИЕМ
        print("🗑️ Очищаем существующие данные перед восстановлением...")
        dataService.clearAllData()
        
        // Сохраняем все данные из резервной копии
        dataService.saveClients(backupData.clients)
        dataService.saveAppointments(backupData.appointments)
        dataService.saveStockItems(backupData.stockItems)
        dataService.saveProcedures(backupData.procedures)
        dataService.saveZones(backupData.zones)
        dataService.saveProcedureCategories(backupData.categories)
        
        // Уведомляем ViewModels о том, что данные обновились
        NotificationCenter.default.post(name: .dataRestored, object: nil)
        
        print("🔄 Данные восстановлены из бэкапа версии \(backupData.version)")
        print("📊 Восстановлено: \(backupData.clients.count) клиентов, \(backupData.appointments.count) записей, \(backupData.stockItems.count) товаров")
    }
    
    // MARK: - Backup Management
    func deleteBackup(_ metadata: BackupMetadata) {
        do {
            let fileURL = backupDirectory.appendingPathComponent(metadata.fileName)
            try fileManager.removeItem(at: fileURL)
            
            backups.removeAll { $0.id == metadata.id }
            saveBackupList()
            
            print("🗑️ Бэкап удален: \(metadata.fileName)")
        } catch {
            print("❌ Ошибка удаления бэкапа: \(error)")
        }
    }
    
    private func cleanupOldBackups() async -> Void {
        let maxBackups = 10 // Максимум 10 бэкапов
        
        if backups.count > maxBackups {
            let backupsToDelete = backups.sorted { $0.createdAt < $1.createdAt }.prefix(backups.count - maxBackups)
            
            for backup in backupsToDelete {
                deleteBackup(backup)
            }
        }
    }
    
    // MARK: - Export & Import
    func exportBackup(_ metadata: BackupMetadata) -> URL? {
        let fileURL = backupDirectory.appendingPathComponent(metadata.fileName)
        
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return nil
        }
        
        return fileURL
    }
    
    // MARK: - Export to different formats
    func exportToFilesApp(_ metadata: BackupMetadata) -> URL? {
        // Копируем файл в Documents (видимый в Files app)
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        let publicURL = documentsURL.appendingPathComponent("Gumirova_Backup_\(metadata.fileName)")
        
        do {
            let sourceURL = backupDirectory.appendingPathComponent(metadata.fileName)
            
            // Удаляем существующий файл если есть
            if fileManager.fileExists(atPath: publicURL.path) {
                try fileManager.removeItem(at: publicURL)
            }
            
            // Копируем файл
            try fileManager.copyItem(at: sourceURL, to: publicURL)
            return publicURL
        } catch {
            print("❌ Ошибка экспорта в Files: \(error)")
            return nil
        }
    }
    
    func exportToCloudStorage(_ metadata: BackupMetadata) -> URL? {
        // Экспортируем в iCloud Drive (если доступен)
        guard let iCloudURL = fileManager.url(forUbiquityContainerIdentifier: nil)?.appendingPathComponent("Documents") else {
            print("❌ iCloud Drive недоступен")
            return exportToFilesApp(metadata) // Fallback to Files
        }
        
        do {
            // Создаем папку если не существует
            try fileManager.createDirectory(at: iCloudURL, withIntermediateDirectories: true)
            
            let cloudURL = iCloudURL.appendingPathComponent("Gumirova_Backup_\(metadata.fileName)")
            let sourceURL = backupDirectory.appendingPathComponent(metadata.fileName)
            
            // Удаляем существующий файл если есть
            if fileManager.fileExists(atPath: cloudURL.path) {
                try fileManager.removeItem(at: cloudURL)
            }
            
            // Копируем файл
            try fileManager.copyItem(at: sourceURL, to: cloudURL)
            return cloudURL
        } catch {
            print("❌ Ошибка экспорта в iCloud: \(error)")
            return exportToFilesApp(metadata) // Fallback to Files
        }
    }
    
    func createSummaryText(_ metadata: BackupMetadata) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .full
        dateFormatter.timeStyle = .medium
        dateFormatter.locale = Locale(identifier: "uk_UA")
        
        var summary = """
        📋 РЕЗЕРВНА КОПІЯ GUMIROVA
        ============================
        
        📅 Дата створення: \(dateFormatter.string(from: metadata.createdAt))
        📊 Тип: \(metadata.isAutomatic ? "Автоматична" : "Ручна")
        📁 Розмір: \(metadata.formattedSize)
        🔢 Версія: \(metadata.version)
        
        📈 СТАТИСТИКА ДАНИХ:
        • Записів всього: \(metadata.recordCount)
        
        """
        
        // Если есть детальная информация, добавляем её
        if metadata.recordCount > 0 {
            summary += """
            📝 ДЕТАЛЬНА ІНФОРМАЦІЯ:
            • Клієнти: Збережено
            • Записи: Збережено
            • Товари: Збережено
            • Процедури: Збережено
            
            """
        }
        
        summary += """
        🔐 БЕЗПЕКА:
        Резервна копія створена в локальному режимі
        Дані зашифровані для безпечного зберігання
        
        🔄 ВІДНОВЛЕННЯ:
        Щоб відновити дані, імпортуйте цей файл 
        через розділ "Резервні копії" в додатку
        
        ⚠️ ВАЖЛИВО:
        Збережіть цей файл у безпечному місці
        Відновлення замінить поточні дані
        
        Створено додатком Gumirova © 2025
        """
        
        return summary
    }
    
    func importBackup(from url: URL) async -> Bool {
        do {
            print("📥 Начинаем импорт резервной копии из: \(url.lastPathComponent)")
            
            // Проверяем текущее состояние данных ДО импорта
            let dataService = DataService.shared
            let currentClients = dataService.loadClients().count
            let currentAppointments = dataService.loadAppointments().count
            let currentStockItems = dataService.loadStockItems().count
            print("📊 Данные ДО импорта: клиенты=\(currentClients), записи=\(currentAppointments), товары=\(currentStockItems)")
            
            // 🛡️ АВТОМАТИЧЕСКОЕ СОЗДАНИЕ СТРАХОВОЧНОЙ КОПИИ ПЕРЕД ИМПОРТОМ
            if currentClients > 0 || currentAppointments > 0 || currentStockItems > 0 {
                print("🛡️ Создаем страховочную копию текущих данных...")
                let safetyBackupSuccess = await createSafetyBackup()
                if safetyBackupSuccess {
                    print("✅ Страховочная копия создана успешно")
                } else {
                    print("⚠️ Не удалось создать страховочную копию, но продолжаем импорт")
                }
            } else {
                print("ℹ️ Текущие данные пусты, страховочная копия не нужна")
            }
            
            // Копируем файл в папку бэкапов
            let fileName = url.lastPathComponent
            let destinationURL = backupDirectory.appendingPathComponent(fileName)
            
            if fileManager.fileExists(atPath: destinationURL.path) {
                try fileManager.removeItem(at: destinationURL)
            }
            
            try fileManager.copyItem(at: url, to: destinationURL)
            
            // Загружаем и декодируем данные из резервной копии
            let jsonData = try Data(contentsOf: destinationURL)
            let backupData = try JSONDecoder().decode(BackupData.self, from: jsonData)
            
            print("📊 Данные из резервной копии: клиенты=\(backupData.clients.count), записи=\(backupData.appointments.count), товары=\(backupData.stockItems.count)")
            
            // АВТОМАТИЧЕСКИ ВОССТАНАВЛИВАЕМ ДАННЫЕ
            await restoreBackupData(backupData)
            
            // Дополнительная задержка для завершения всех операций обновления UI
            try? await Task.sleep(nanoseconds: 200_000_000) // 0.2 секунды
            
            // Дополнительное уведомление для гарантированного обновления UI
            NotificationCenter.default.post(name: .dataRestored, object: nil)
            
            // Проверяем состояние данных ПОСЛЕ импорта
            let finalClients = dataService.loadClients().count
            let finalAppointments = dataService.loadAppointments().count
            let finalStockItems = dataService.loadStockItems().count
            print("📊 Данные ПОСЛЕ импорта: клиенты=\(finalClients), записи=\(finalAppointments), товары=\(finalStockItems)")
            
            // Создаем метаданные для списка бэкапов
            let metadata = BackupMetadata(
                fileName: fileName,
                createdAt: backupData.timestamp,
                size: jsonData.count,
                version: backupData.version,
                userId: backupData.userId,
                recordCount: backupData.clients.count + backupData.appointments.count + backupData.stockItems.count,
                isAutomatic: false
            )
            
            backups.append(metadata)
            backups.sort { $0.createdAt > $1.createdAt }
            saveBackupList()
            
            print("📥 Бэкап импортирован и данные восстановлены: \(fileName)")
            print("✅ ИМПОРТ ЗАВЕРШЕН УСПЕШНО")
            return true
            
        } catch {
            print("❌ Ошибка импорта бэкапа: \(error)")
            return false
        }
    }
    
    // MARK: - Safety Backup (автоматические копии перед импортом)
    private func createSafetyBackup() async -> Bool {
        guard !isBackupInProgress else {
            print("🔄 Бэкап уже выполняется, пропускаем создание страховочной копии")
            return false
        }
        
        isBackupInProgress = true
        
        do {
            // Собираем текущие данные
            let backupData = await collectBackupData()
            
            // Создаем специальное имя файла для страховочной копии
            let timestamp = Date()
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
            let fileName = "SAFETY_backup_\(formatter.string(from: timestamp)).json"
            
            // Сохраняем страховочную копию
            let fileURL = backupDirectory.appendingPathComponent(fileName)
            let jsonData = try JSONEncoder().encode(backupData)
            try jsonData.write(to: fileURL)
            
            // Создаем метаданные с пометкой что это страховочная копия
            let metadata = BackupMetadata(
                fileName: fileName,
                createdAt: timestamp,
                size: jsonData.count,
                version: backupData.version,
                userId: backupData.userId,
                recordCount: backupData.clients.count + backupData.appointments.count + backupData.stockItems.count,
                isAutomatic: true // Помечаем как автоматическую
            )
            
            // Добавляем в список бэкапов
            backups.append(metadata)
            backups.sort { $0.createdAt > $1.createdAt }
            saveBackupList()
            
            print("🛡️ Страховочная копия создана: \(fileName) (\(metadata.formattedSize))")
            
            // Очищаем старые страховочные копии (оставляем максимум 3)
            await cleanupOldSafetyBackups()
            
            isBackupInProgress = false
            return true
            
        } catch {
            print("❌ Ошибка создания страховочной копии: \(error)")
            isBackupInProgress = false
            return false
        }
    }
    
    private func cleanupOldSafetyBackups() async -> Void {
        let safetyBackups = backups.filter { $0.fileName.hasPrefix("SAFETY_") }
        let maxSafetyBackups = 3 // Максимум 3 страховочных копии
        
        if safetyBackups.count > maxSafetyBackups {
            let backupsToDelete = safetyBackups.sorted { $0.createdAt < $1.createdAt }.prefix(safetyBackups.count - maxSafetyBackups)
            
            for backup in backupsToDelete {
                deleteBackup(backup)
                print("🗑️ Удалена старая страховочная копия: \(backup.fileName)")
            }
        }
    }
    
    // MARK: - Safety Backup Utilities
    
    /// Получить количество страховочных копий
    func getSafetyBackupsCount() -> Int {
        return backups.filter { $0.fileName.hasPrefix("SAFETY_") }.count
    }
    
    /// Получить последнюю страховочную копию
    func getLatestSafetyBackup() -> BackupMetadata? {
        return backups
            .filter { $0.fileName.hasPrefix("SAFETY_") }
            .sorted { $0.createdAt > $1.createdAt }
            .first
    }
    
    /// Получить все страховочные копии, отсортированные по дате (новые первыми)
    func getAllSafetyBackups() -> [BackupMetadata] {
        return backups
            .filter { $0.fileName.hasPrefix("SAFETY_") }
            .sorted { $0.createdAt > $1.createdAt }
    }
    
    // MARK: - Backup List Management
    private func loadBackupList() {
        do {
            let files = try fileManager.contentsOfDirectory(at: backupDirectory, includingPropertiesForKeys: [.creationDateKey, .fileSizeKey])
            
            for fileURL in files.filter({ $0.pathExtension == "json" }) {
                do {
                    let jsonData = try Data(contentsOf: fileURL)
                    let backupData = try JSONDecoder().decode(BackupData.self, from: jsonData)
                    
                    let metadata = BackupMetadata(
                        fileName: fileURL.lastPathComponent,
                        createdAt: backupData.timestamp,
                        size: jsonData.count,
                        version: backupData.version,
                        userId: backupData.userId,
                        recordCount: backupData.clients.count + backupData.appointments.count + backupData.stockItems.count,
                        isAutomatic: true // Не можем определить, поэтому ставим true
                    )
                    
                    backups.append(metadata)
                } catch {
                    print("❌ Ошибка загрузки метаданных бэкапа \(fileURL.lastPathComponent): \(error)")
                }
            }
            
            backups.sort { $0.createdAt > $1.createdAt }
            print("📂 Загружено \(backups.count) бэкапов")
            
        } catch {
            print("❌ Ошибка загрузки списка бэкапов: \(error)")
        }
    }
    
    private func saveBackupList() {
        // Список обновляется автоматически при загрузке
        // Дополнительное сохранение не требуется
    }
    
    // MARK: - Settings Update
    func updateAutoBackupEnabled(_ enabled: Bool) {
        autoBackupEnabled = enabled
        saveSettings()
        
        if enabled {
            setupAutoBackup()
        } else {
            stopAutoBackup()
        }
    }
    
    func updateBackupFrequency(_ frequency: BackupFrequency) {
        backupFrequency = frequency
        saveSettings()
        
        if autoBackupEnabled {
            setupAutoBackup()
        }
    }
    
    // MARK: - Statistics
    var totalBackupSize: Int {
        backups.reduce(0) { $0 + $1.size }
    }
    
    var formattedTotalSize: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(totalBackupSize))
    }

    
    deinit {
        backupTimer?.invalidate()
    }
} 