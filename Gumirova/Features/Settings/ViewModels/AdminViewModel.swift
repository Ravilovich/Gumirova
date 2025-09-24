//
//  AdminViewModel.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 01.07.2025.
//

import SwiftUI
import UIKit

// Notification names определены в NotificationService.swift

class AdminViewModel: ObservableObject {
    @Published var zones: [Zone] = []
    @Published var procedureCategories: [ProcedureCategory] = []
    
    // Backup/Restore
    @Published var lastBackupDate: Date?
    @Published var autoBackupEnabled: Bool = true
    
    // Склад препаратов
    @Published var stockItems: [StockItem] = []
    @Published var stockTransactions: [StockTransaction] = []
    
    // Остатки препаратов у клиентов
    @Published var clientDrugBalances: [ClientDrugBalance] = []
    @Published var clientBalanceTransactions: [ClientBalanceTransaction] = []
    
    // MARK: - Properties
    @Published var appointments: [Appointment] = []
    @Published var clients: [Client] = []
    @Published var procedureResults: [ProcedureResult] = []
    @Published var showPriceSettingReminder = false // Флаг для показа напоминания о настройке цен
    @Published var shouldNavigateToProfile = false {
        didSet {
            print("DEBUG: AdminViewModel.shouldNavigateToProfile изменен на \(shouldNavigateToProfile)")
        }
    }
    @Published var shouldSwitchToProfileTab = false {
        didSet {
            print("DEBUG: AdminViewModel.shouldSwitchToProfileTab изменен на \(shouldSwitchToProfileTab)")
        }
    }
    @Published var shouldShowProcedureSettings = false {
        didSet {
            print("DEBUG: AdminViewModel.shouldShowProcedureSettings изменен на \(shouldShowProcedureSettings)")
        }
    }
    
    init() {
        NSLog("🔄 AdminViewModel.init() начинается")
        loadDataIfNeeded()
        
        // Загружаем данные из прайса если это первый запуск
        if procedureCategories.isEmpty && stockItems.isEmpty {
            NSLog("📋 Первый запуск - загружаем данные из прайса")
            loadSampleData()
        } else {
            NSLog("📋 Данные уже существуют - пропускаем загрузку из прайса")
            NSLog("📊 Категорий услуг: \(procedureCategories.count)")
            NSLog("📦 Препаратов на складе: \(stockItems.count)")
        }
        
        // Подписываемся на восстановление данных из резервной копии
        NotificationCenter.default.addObserver(
            forName: .dataRestored,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleDataRestored()
            }
        }
        
        NSLog("✅ AdminViewModel.init() завершен")
    }
    
    func loadDataIfNeeded() {
        // Загружаем данные если хотя бы один из разделов пустой
        let needsLoad = zones.isEmpty
            || procedureCategories.isEmpty
            || stockItems.isEmpty
            || stockTransactions.isEmpty
            || clientDrugBalances.isEmpty
            || clientBalanceTransactions.isEmpty
        guard needsLoad else { return }
        loadAllData()
    }
    
    private func loadAllData() {
        self.zones = DataService.shared.loadZones()
        self.procedureCategories = DataService.shared.loadProcedureCategories()
        self.stockItems = DataService.shared.loadStockItems()
        self.stockTransactions = DataService.shared.loadStockTransactions()
        self.clientDrugBalances = DataService.shared.loadClientDrugBalances()
        self.clientBalanceTransactions = DataService.shared.loadClientBalanceTransactions()
                
        // Если данных нет, создаем базовые зоны
        if zones.isEmpty {
            zones = [Zone(name: "Основний кабінет", address: "")]
            saveZones()
        }
    }
    
    private func saveZones() {
        DataService.shared.saveZones(zones)
    }
    
    func addZone(_ zone: Zone) {
        zones.append(zone)
        saveZones()
    }
    
    func updateZone(_ zone: Zone) {
        if let index = zones.firstIndex(where: { $0.id == zone.id }) {
            zones[index] = zone
            saveZones()
        }
    }
    
    func deleteZone(_ zone: Zone) {
        zones.removeAll { $0.id == zone.id }
        saveZones()
    }
    
    // MARK: - Recovery Functions
    func getAvailableBackups() -> [String] {
        let allKeys = UserDefaults.standard.dictionaryRepresentation().keys
        // Поддерживаем все типы резервных копий
        let oldBackups = allKeys.filter { $0.hasPrefix("procedures_backup_") }
        let fullBackups = allKeys.filter { $0.hasPrefix("full_backup_") }
        let autoBackups = allKeys.filter { $0.hasPrefix("auto_backup_") }
        return (oldBackups + fullBackups + autoBackups).sorted()
    }
    
    func restoreFromBackup(_ backupKey: String) -> Bool {
        guard let backupData = UserDefaults.standard.data(forKey: backupKey) else {
            print("❌ Резервна копія не знайдена: \(backupKey)")
            return false
        }
        
        // Поддерживаем только полные резервные копии
        return restoreFullBackup(from: backupData, backupKey: backupKey)
    }
    
    private func restoreFullBackup(from backupData: Data, backupKey: String) -> Bool {
        do {
            guard let backupDict = try JSONSerialization.jsonObject(with: backupData) as? [String: Any] else {
                print("❌ Неможливо розпакувати повну резервну копію")
                return false
            }
            
            var restoredCount = 0
            
            // 1. Восстанавливаем зоны/кабинеты
            if let zonesString = backupDict["zones"] as? String,
               let zonesData = Data(base64Encoded: zonesString) {
                if let restoredZones = try? JSONDecoder().decode([Zone].self, from: zonesData) {
                    zones = restoredZones
                    saveZones()
                    print("✅ Відновлено кабінети: \(zones.count) шт.")
                    restoredCount += 1
                }
            } else if let zonesData = backupDict["zones"] as? Data {
                // Обратная совместимость со старыми копиями
                if let restoredZones = try? JSONDecoder().decode([Zone].self, from: zonesData) {
                    zones = restoredZones
                    saveZones()
                    print("✅ Відновлено кабінети: \(zones.count) шт.")
                    restoredCount += 1
                }
            }
            
            // 2. Восстанавливаем категории услуг
            if let categoriesString = backupDict["procedureCategories"] as? String,
               let categoriesData = Data(base64Encoded: categoriesString) {
                if let restoredCategories = try? JSONDecoder().decode([ProcedureCategory].self, from: categoriesData) {
                    procedureCategories = restoredCategories
                    saveProcedureCategories()
                    print("✅ Відновлено категорії услуг: \(procedureCategories.count) шт.")
                    restoredCount += 1
                }
            } else if let categoriesData = backupDict["procedureCategories"] as? Data {
                // Обратная совместимость со старыми копиями
                if let restoredCategories = try? JSONDecoder().decode([ProcedureCategory].self, from: categoriesData) {
                    procedureCategories = restoredCategories
                    saveProcedureCategories()
                    print("✅ Відновлено категорії услуг: \(procedureCategories.count) шт.")
                    restoredCount += 1
                }
            }
            
            // 3. Восстанавливаем клиентов
            if let clientsString = backupDict["clients"] as? String,
               let clientsData = Data(base64Encoded: clientsString) {
                UserDefaults.standard.set(clientsData, forKey: "clients_key")
                print("✅ Відновлено клієнтів")
                restoredCount += 1
            } else if let clientsData = backupDict["clients"] as? Data {
                // Обратная совместимость со старыми копиями
                UserDefaults.standard.set(clientsData, forKey: "clients_key")
                print("✅ Відновлено клієнтів")
                restoredCount += 1
            }
            
            // 4. Восстанавливаем записи
            if let appointmentsString = backupDict["appointments"] as? String,
               let appointmentsData = Data(base64Encoded: appointmentsString) {
                UserDefaults.standard.set(appointmentsData, forKey: "appointments_key")
                print("✅ Відновлено записи")
                restoredCount += 1
            } else if let appointmentsData = backupDict["appointments"] as? Data {
                // Обратная совместимость со старыми копиями
                UserDefaults.standard.set(appointmentsData, forKey: "appointments_key")
                print("✅ Відновлено записи")
                restoredCount += 1
            }
            
            // 5. Восстанавливаем товары/склад
            if let productsString = backupDict["products"] as? String,
               let productsData = Data(base64Encoded: productsString) {
                UserDefaults.standard.set(productsData, forKey: "products_key")
                print("✅ Відновлено товари")
                restoredCount += 1
            } else if let productsData = backupDict["products"] as? Data {
                // Обратная совместимость со старыми копиями
                UserDefaults.standard.set(productsData, forKey: "products_key")
                print("✅ Відновлено товари")
                restoredCount += 1
            }
            
            // 5. Показываем информацию о восстановлении
            if let backupInfo = backupDict["backup_info"] as? [String: Any] {
                if let device = backupInfo["device"] as? String,
                   let timestamp = backupInfo["timestamp"] as? Int {
                    let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
                    let formatter = DateFormatter()
                    formatter.dateStyle = .short
                    formatter.timeStyle = .short
                    print("✅ Відновлено з пристрою: \(device), дата: \(formatter.string(from: date))")
                }
            }
            
            print("✅ 🎉 ПОВНЕ ВІДНОВЛЕННЯ ЗАВЕРШЕНО! Відновлено \(restoredCount) типів даних з резервної копії \(backupKey)")
            return true
            
        } catch {
            print("❌ Помилка відновлення повної резервної копії \(backupKey): \(error)")
            return false
        }
    }
    
    func clearOldDataAndStartFresh() {
        print("🧹 Починаємо повну очистку даних...")
        
        // Очищаем все данные
        clearAllData()
        
        // Создаем базовую настройку
        zones = [Zone(name: "Основний кабінет", address: "")]
        saveZones()
        
        // Уведомляем все части приложения об очистке данных
        NotificationCenter.default.post(name: .dataCleared, object: nil)
        
        print("✅ Готово! Тепер можна додавати нові дані.")
    }
    
    // MARK: - Data Management
    func clearAllData() {
        // Очищаем все данные приложения
        zones = []
        procedureCategories = []
        stockItems = []
        stockTransactions = []
        
        // Используем DataService для очистки всех данных
        DataService.shared.clearAllData()
        
        // Создаем базовую зону
        zones = [Zone(name: "Основний кабінет", address: "")]
        saveZones()
        
        print("🗑️ Всі дані очищено. Готово для реальних даних!")
    }
    
    func getDataSummary() -> String {
        return DataService.shared.getDataSummary()
    }
    
    // MARK: - Automatic Backup Management
    private func checkAndCreateAutomaticBackup() {
        let lastBackupKey = "last_automatic_backup_date"
        let backupIntervalDays: Double = 3 // Каждые 3 дня
        
        let lastBackupDate = UserDefaults.standard.object(forKey: lastBackupKey) as? Date ?? Date.distantPast
        let daysSinceLastBackup = Date().timeIntervalSince(lastBackupDate) / (24 * 60 * 60)
        
        if daysSinceLastBackup >= backupIntervalDays {
            print("📅 Пройшло \(Int(daysSinceLastBackup)) днів з останньої автоматичної резервної копії")
            createAutomaticBackup()
            UserDefaults.standard.set(Date(), forKey: lastBackupKey)
        } else {
            let daysLeft = Int(backupIntervalDays - daysSinceLastBackup)
            print("📅 Наступна автоматична резервна копія через \(daysLeft) дн.")
        }
    }
    
    private func createAutomaticBackup() {
        let timestamp = Int(Date().timeIntervalSince1970)
        let backupKey = "auto_backup_\(timestamp)"
        
        var backupData: [String: Any] = [:]
        
        // Сохраняем все типы данных (конвертируем Data в Base64 строки)
        if let zonesData = try? JSONEncoder().encode(zones) {
            backupData["zones"] = zonesData.base64EncodedString()
            print("📅 Автоматична резервна копія: кабінети (\(zones.count) шт.)")
        }
        
        if let categoriesData = try? JSONEncoder().encode(procedureCategories) {
            backupData["procedureCategories"] = categoriesData.base64EncodedString()
            print("📅 Автоматична резервна копія: категорії услуг (\(procedureCategories.count) шт.)")
        }
        
        if let clientsData = UserDefaults.standard.data(forKey: "clients_key") {
            backupData["clients"] = clientsData.base64EncodedString()
            print("📅 Автоматична резервна копія: клієнти")
        }
        
        if let appointmentsData = UserDefaults.standard.data(forKey: "appointments_key") {
            backupData["appointments"] = appointmentsData.base64EncodedString()
            print("📅 Автоматична резервна копія: записи")
        }
        
        if let productsData = UserDefaults.standard.data(forKey: "products_key") {
            backupData["products"] = productsData.base64EncodedString()
            print("📅 Автоматична резервна копія: товари")
        }
        
        // Метаданные для автоматической копии
        backupData["backup_info"] = [
            "timestamp": timestamp,
            "version": "1.0",
            "device": UIDevice.current.name,
            "app_version": Bundle.main.infoDictionary?["CFBundleShortVersionString"] ?? "1.0",
            "backup_type": "automatic_3_days"
        ]
        
        // Сохраняем автоматическую резервную копию
        if let finalBackupData = try? JSONSerialization.data(withJSONObject: backupData) {
            UserDefaults.standard.set(finalBackupData, forKey: backupKey)
            print("📅 ✅ Автоматична резервна копія створена: \(backupKey)")
            print("📅 📊 Розмір: \(finalBackupData.count) байт")
            
            // Уведомление о создании автоматической копии
            DispatchQueue.main.async {
                // Можно добавить уведомление пользователю если нужно
            }
        } else {
            print("❌ Помилка створення автоматичної резервної копії")
        }
    }
    
    func getAutomaticBackupInfo() -> String {
        let lastBackupKey = "last_automatic_backup_date"
        let backupIntervalDays: Double = 3
        
        if let lastBackupDate = UserDefaults.standard.object(forKey: lastBackupKey) as? Date {
            let daysSinceLastBackup = Date().timeIntervalSince(lastBackupDate) / (24 * 60 * 60)
            let daysLeft = max(0, Int(backupIntervalDays - daysSinceLastBackup))
            
            let formatter = DateFormatter()
            formatter.dateStyle = .short
            formatter.timeStyle = .short
            formatter.locale = Locale(identifier: "uk_UA")
            
            if daysLeft == 0 {
                return "Наступна автоматична копія: сьогодні"
            } else {
                return "Остання копія: \(formatter.string(from: lastBackupDate))\nНаступна через: \(daysLeft) дн."
            }
        } else {
            return "Автоматичні копії: кожні 3 дні\nПерша копія буде створена сьогодні"
        }
    }
    
    func createManualBackup() {
        // Создаем полную резервную копию ВСЕХ данных приложения
        let timestamp = Int(Date().timeIntervalSince1970)
        let backupKey = "full_backup_\(timestamp)"
        
        var backupData: [String: Any] = [:]
        
        // 1. Сохраняем зоны/кабинеты
        if let zonesData = try? JSONEncoder().encode(zones) {
            backupData["zones"] = zonesData.base64EncodedString()
            print("💾 Кабінети добавлены в резервную копию: \(zones.count) шт.")
        }
        
        // 2. Сохраняем категории услуг
        if let categoriesData = try? JSONEncoder().encode(procedureCategories) {
            backupData["procedureCategories"] = categoriesData.base64EncodedString()
            print("💾 Категорії услуг добавлены в резервную копию: \(procedureCategories.count) шт.")
        }
        
        // 3. Сохраняем клиентов
        if let clientsData = UserDefaults.standard.data(forKey: "clients_key") {
            backupData["clients"] = clientsData.base64EncodedString()
            print("💾 Клієнти добавлены в резервную копию")
        }
        
        // 4. Сохраняем записи
        if let appointmentsData = UserDefaults.standard.data(forKey: "appointments_key") {
            backupData["appointments"] = appointmentsData.base64EncodedString()
            print("💾 Записи добавлены в резервную копию")
        }
        
        // 5. Сохраняем товары/склад
        if let productsData = UserDefaults.standard.data(forKey: "products_key") {
            backupData["products"] = productsData.base64EncodedString()
            print("💾 Товари добавлены в резервную копию")
        }
        
        // 6. Сохраняем метаданные резервной копии
        backupData["backup_info"] = [
            "timestamp": timestamp,
            "version": "1.0",
            "device": UIDevice.current.name,
            "app_version": Bundle.main.infoDictionary?["CFBundleShortVersionString"] ?? "1.0"
        ]
        
        // Сохраняем полную резервную копию
        if let finalBackupData = try? JSONSerialization.data(withJSONObject: backupData) {
            UserDefaults.standard.set(finalBackupData, forKey: backupKey)
            print("💾 ✅ Створено повну резервну копію: \(backupKey)")
            print("💾 📊 Розмір: \(finalBackupData.count) байт")
        } else {
            print("❌ Помилка створення резервної копії")
        }
    }
    
    // MARK: - Procedure Categories Management (NEW)
    func saveProcedureCategories() {
        DataService.shared.saveProcedureCategories(procedureCategories)
    }
    
    // MARK: - General Save Method for Stock Data
    func saveData() {
        // Сохраняем все данные склада и услуг
        saveProcedureCategories()
        DataService.shared.saveStockItems(stockItems)
        DataService.shared.saveStockTransactions(stockTransactions)
        DataService.shared.saveClientDrugBalances(clientDrugBalances)
        DataService.shared.saveClientBalanceTransactions(clientBalanceTransactions)
    }
    
    func addProcedureCategory(_ category: ProcedureCategory) async {
        print("🔄 AdminViewModel.addProcedureCategory() вызвана")
        print("📋 Категория: \(category.name)")
        
        // Добавляем в локальный массив немедленно
        procedureCategories.append(category)
        saveProcedureCategories()
        print("💾 Категория сохранена в локальное хранилище")
        
        print("✅ Категория услуг сохранена локально: \(category.name)")
        
        // Простое логирование вместо отсутствующего showSuccess
        print("🎉 Категория услуг \(category.name) успешно сохранена")
    }
    
    func updateProcedureCategory(_ category: ProcedureCategory) {
        if let index = procedureCategories.firstIndex(where: { $0.id == category.id }) {
            procedureCategories[index] = category
            saveProcedureCategories()
        }
    }
    
    func deleteProcedureCategory(_ category: ProcedureCategory) {
        procedureCategories.removeAll { $0.id == category.id }
        saveProcedureCategories()
    }
    
    // MARK: - Склад препаратов
    
    // Добавить новый препарат на склад
    @MainActor
    func addStockItem(_ item: StockItem) {
        NSLog("🔄 AdminViewModel.addStockItem() вызвана")
        NSLog("📦 Препарат: \(item.name)")
        NSLog("💾 Сохраняем локально...")
        
        stockItems.append(item)
        saveData()
        NSLog("✅ Препарат успешно сохранен в локальное хранилище")
        NSLog("📋 Всего препаратов: \(stockItems.count)")
    }
    
    // Обновить препарат на складе
    func updateStockItem(_ item: StockItem) {
        if let index = stockItems.firstIndex(where: { $0.id == item.id }) {
            stockItems[index] = item
            saveData()
        }
    }
    
    // Удалить препарат со склада
    func deleteStockItem(_ item: StockItem) {
        stockItems.removeAll { $0.id == item.id }
        stockTransactions.removeAll { $0.stockItemId == item.id }
        saveData()
    }
    
    // Поступление товара на склад
    func addStockIncoming(stockItemId: UUID, quantity: Int, purchasePrice: Double) {
        print("🔄 AdminViewModel.addStockIncoming() вызван")
        print("🆔 Stock Item ID: \(stockItemId)")
        print("🔢 Количество: \(quantity)")
        print("💰 Закупочная цена: \(purchasePrice) грн")
        
        guard let index = stockItems.firstIndex(where: { $0.id == stockItemId }) else { 
            print("❌ Препарат с ID \(stockItemId) не найден!")
            return 
        }
        
        print("📦 Найден препарат: \(stockItems[index].name)")
        print("📊 Текущий остаток: \(stockItems[index].currentStock)")
        print("💰 Старая закупочная цена: \(stockItems[index].purchasePrice) грн")
        
        // Увеличиваем остаток
        stockItems[index].currentStock += quantity
        
        // Обновляем закупочную цену
        stockItems[index].purchasePrice = purchasePrice
        
        print("📈 Новый остаток: \(stockItems[index].currentStock)")
        print("💰 Новая закупочная цена: \(stockItems[index].purchasePrice) грн")
        
        // Создаем транзакцию с автоматической причиной
        let transaction = StockTransaction(
            stockItemId: stockItemId,
            type: .incoming,
            quantity: quantity,
            reason: "Поповнення залишків (\(purchasePrice) грн/од.)"
        )
        stockTransactions.append(transaction)
        print("📋 Транзакция создана: \(transaction.id)")
        print("📊 Всего транзакций: \(stockTransactions.count)")
        
        saveData()
        print("💾 Данные сохранены")
        print("✅ Поступление обработано успешно")
    }
    
    // Списание препарата (при услуге)
    func consumeStock(stockItemId: UUID, quantity: Int, reason: String, clientId: UUID? = nil, visitId: UUID? = nil) {
        guard let index = stockItems.firstIndex(where: { $0.id == stockItemId }) else { return }
        
        // Проверяем, достаточно ли остатков
        guard stockItems[index].currentStock >= quantity else {
            print("Недостаточно остатков препарата: \(stockItems[index].name)")
            return
        }
        
        // Уменьшаем остаток
        stockItems[index].currentStock -= quantity
        
        // Создаем транзакцию
        let transaction = StockTransaction(
            stockItemId: stockItemId,
            type: .consumption,
            quantity: -quantity,
            reason: reason,
            clientId: clientId,
            visitId: visitId
        )
        stockTransactions.append(transaction)
        
        saveData()
    }
    
    // Корректировка остатков
    func adjustStock(stockItemId: UUID, newQuantity: Int, reason: String) {
        guard let index = stockItems.firstIndex(where: { $0.id == stockItemId }) else { return }
        
        let currentStock = stockItems[index].currentStock
        let difference = newQuantity - currentStock
        
        // Обновляем остаток
        stockItems[index].currentStock = newQuantity
        
        // Создаем транзакцию
        let transaction = StockTransaction(
            stockItemId: stockItemId,
            type: .adjustment,
            quantity: difference,
            reason: reason
        )
        stockTransactions.append(transaction)
        
        saveData()
    }
    
    // Получить препарат по ID
    func getStockItem(by id: UUID) -> StockItem? {
        return stockItems.first { $0.id == id }
    }
    
    // Получить препарат по связанному препарату из настроек
    func getStockItemByPreparation(by preparationId: UUID) -> StockItem? {
        return stockItems.first { $0.linkedPreparationId == preparationId }
    }
    
    // Получить транзакции для препарата
    func getTransactions(for stockItemId: UUID) -> [StockTransaction] {
        return stockTransactions.filter { $0.stockItemId == stockItemId }
            .sorted { $0.createdAt > $1.createdAt }
    }
    
    // Получить препараты с низким остатком
    var lowStockItems: [StockItem] {
        return stockItems.filter { $0.isLowStock && $0.isActive }
    }
    
    // Получить просроченные препараты
    var expiredStockItems: [StockItem] {
        return stockItems.filter { $0.isExpired && $0.isActive }
    }
    
    // Автоматическое списание препарата при услуге
    func autoConsumeForProcedure(preparation: ZonePreparation, unitsUsed: Int, clientId: UUID, visitId: UUID) {
        // 🔧 ВРЕМЕННО ОТКЛЮЧЕНО до реализации новой архитектуры
        print("⚠️ Автоматическое списание временно отключено")
        
        /*
        // Ищем препарат на складе, связанный с этим препаратом из настроек
        guard let stockItem = getStockItemByPreparation(by: preparation.id) else {
            print("Препарат \(preparation.name) не найден на складе")
            return
        }
        
        // Списываем препарат
        let reason = "Услуга: \(preparation.name)"
        consumeStock(
            stockItemId: stockItem.id,
            quantity: unitsUsed,
            reason: reason,
            clientId: clientId,
            visitId: visitId
        )
        */
    }
    
    // Синхронизация препаратов со складом при изменении настроек
    func syncStockWithSettings() {
        // 🔧 ВРЕМЕННО ОТКЛЮЧЕНО до реализации новой архитектуры
        print("⚠️ Синхронизация со складом временно отключена")
        
        /*
        // Собираем все препараты из настроек
        let allPreparations = procedureCategories.flatMap { category in
            category.zones.flatMap { zone in
                zone.preparations
            }
        }
        
        // Для каждого препарата из настроек проверяем, есть ли он на складе
        for preparation in allPreparations {
            if !stockItems.contains(where: { $0.linkedPreparationId == preparation.id }) {
                // Если препарата нет на складе, создаем его
                let stockItem = StockItem(
                    name: preparation.displayName,
                    linkedPreparationId: preparation.id,
                    unitType: preparation.displayName.lowercased().contains("ботулин") ? .units : .pieces,
                    unitsInPackage: preparation.displayName.lowercased().contains("ботулин") ? 500 : 1,
                    minStock: 50
                )
                stockItems.append(stockItem)
            }
        }
        
        saveData()
        */
    }
    
    // MARK: - Импорт препаратов из услуг
    
    @MainActor
    func importPreparationsFromProcedures() {
        // 🔧 ВРЕМЕННО ОТКЛЮЧЕНО до реализации новой архитектуры
        print("⚠️ Импорт препаратов временно отключен")
        
        /*
        NSLog("🔄 Импорт препаратов из услуг...")
        
        // Собираем все препараты из всех категорий и зон
        var allPreparations: [ZonePreparation] = []
        
        for category in procedureCategories {
            for zone in category.zones {
                allPreparations.append(contentsOf: zone.preparations)
            }
        }
        
        NSLog("📋 Найдено препаратов в услугах: \(allPreparations.count)")
        
        // Создаем уникальные препараты по названию
        var uniquePreparations: [String: ZonePreparation] = [:]
        
        for preparation in allPreparations {
            let key = preparation.displayName.lowercased().trimmingCharacters(in: .whitespaces)
            if uniquePreparations[key] == nil {
                uniquePreparations[key] = preparation
            }
        }
        
        NSLog("📦 Уникальных препаратов: \(uniquePreparations.count)")
        
        // Создаем StockItem для каждого уникального препарата
        var importedCount = 0
        
        for (_, preparation) in uniquePreparations {
            // Проверяем, есть ли уже такой препарат на складе
            let existingItem = stockItems.first { stockItem in
                stockItem.name.lowercased().trimmingCharacters(in: .whitespaces) == 
                preparation.displayName.lowercased().trimmingCharacters(in: .whitespaces)
            }
            
            if existingItem == nil {
                // Определяем тип единиц на основе названия
                let unitType: StockUnitType = {
                    let name = preparation.displayName.lowercased()
                    if name.contains("ботулин") || name.contains("medytoxin") || name.contains("dysport") {
                        return .units
                    } else if name.contains("філер") || name.contains("juvederm") || name.contains("stylage") {
                        return .pieces
                    } else if name.contains("розчин") || name.contains("serum") {
                        return .bottles
                    } else {
                        return .pieces
                    }
                }()
                
                // Определяем единицы в упаковке
                let unitsInPackage: Int = {
                    if unitType == .units {
                        return 500  // Для ботулотоксина
                    } else {
                        return 1    // Для филлеров и других препаратов
                    }
                }()
                
                // Создаем StockItem только с названием, остальное пользователь заполнит
                let stockItem = StockItem(
                    name: preparation.displayName,
                    linkedPreparationId: preparation.id,
                    unitType: unitType,
                    unitsInPackage: unitsInPackage,
                    currentStock: 0,        // Нулевой остаток
                    minStock: 0,            // Минимальный остаток не задан
                    purchasePrice: 0,       // Цена не задана
                    supplier: "",           // Поставщик не задан
                    expiryDate: nil,        // Срок годности не задан
                    isActive: true
                )
                
                stockItems.append(stockItem)
                importedCount += 1
                
                NSLog("✅ Импортирован: \(preparation.displayName) (\(unitType.displayName))")
            } else {
                NSLog("⚠️ Препарат уже существует: \(preparation.displayName)")
            }
        }
        
        // Сохраняем изменения
        saveData()
        
        NSLog("🎉 Импорт завершен!")
        NSLog("📊 Всего импортировано: \(importedCount) препаратов")
        NSLog("📦 Препаратов на складе: \(stockItems.count)")
        */
    }
    
    // MARK: - Остатки препаратов у клиентов
    
    // Создать остаток препарата у клиента (при покупке филеров)
    func createClientDrugBalance(clientId: UUID, stockItemId: UUID, purchasedUnits: Double, 
                                unitPrice: Double, expiryWeeks: Int = 4, notes: String = "") {
        let totalPrice = purchasedUnits * unitPrice
        
        // Создаем запись остатка
        let balance = ClientDrugBalance(
            clientId: clientId,
            stockItemId: stockItemId,
            remainingUnits: purchasedUnits,
            purchasedUnits: purchasedUnits,
            purchasePrice: totalPrice,
            expiryWeeks: expiryWeeks,
            notes: notes
        )
        
        clientDrugBalances.append(balance)
        
        // Создаем транзакцию покупки
        let transaction = ClientBalanceTransaction(
            balanceId: balance.id,
            type: .purchase,
            unitsChanged: purchasedUnits,
            reason: "Покупка \(purchasedUnits) \(getStockItem(by: stockItemId)?.unitType.displayName ?? "од.")"
        )
        
        clientBalanceTransactions.append(transaction)
        saveData()
    }
    
    // Использовать остаток препарата у клиента (при доколе)
    func useClientDrugBalance(balanceId: UUID, unitsUsed: Double, reason: String) {
        guard let index = clientDrugBalances.firstIndex(where: { $0.id == balanceId }) else { return }
        guard clientDrugBalances[index].remainingUnits >= unitsUsed else {
            print("Недостаточно остатков препарата у клиента")
            return
        }
        
        // Уменьшаем остаток
        clientDrugBalances[index].remainingUnits -= unitsUsed
        
        // Если остаток стал нулевым, деактивируем запись
        if clientDrugBalances[index].remainingUnits <= 0 {
            clientDrugBalances[index].isActive = false
        }
        
        // Создаем транзакцию использования
        let transaction = ClientBalanceTransaction(
            balanceId: balanceId,
            type: .usage,
            unitsChanged: -unitsUsed,
            reason: reason
        )
        
        clientBalanceTransactions.append(transaction)
        saveData()
    }
    
    // Утилизировать просроченный остаток препарата
    func disposeExpiredBalance(balanceId: UUID, reason: String = "Просрочка") {
        guard let index = clientDrugBalances.firstIndex(where: { $0.id == balanceId }) else { return }
        let remainingUnits = clientDrugBalances[index].remainingUnits
        
        // Утилизируем остаток
        clientDrugBalances[index].remainingUnits = 0
        clientDrugBalances[index].isActive = false
        
        // Создаем транзакцию утилизации
        let transaction = ClientBalanceTransaction(
            balanceId: balanceId,
            type: .disposal,
            unitsChanged: -remainingUnits,
            reason: reason
        )
        
        clientBalanceTransactions.append(transaction)
        saveData()
    }
    
    // Получить активные остатки клиента
    func getClientActiveBalances(clientId: UUID) -> [ClientDrugBalance] {
        return clientDrugBalances.filter { 
            $0.clientId == clientId && $0.isActive && $0.remainingUnits > 0 
        }
    }
    
    // Получить остатки конкретного препарата у клиента
    func getClientBalanceForDrug(clientId: UUID, stockItemId: UUID) -> ClientDrugBalance? {
        return clientDrugBalances.first { 
            $0.clientId == clientId && $0.stockItemId == stockItemId && 
            $0.isActive && $0.remainingUnits > 0 
        }
    }
    
    // Получить историю операций с остатком
    func getBalanceTransactions(for balanceId: UUID) -> [ClientBalanceTransaction] {
        return clientBalanceTransactions.filter { $0.balanceId == balanceId }
            .sorted { $0.createdAt > $1.createdAt }
    }
    
    // Получить просроченные остатки
    var expiredClientBalances: [ClientDrugBalance] {
        return clientDrugBalances.filter { $0.isExpired && $0.isActive && $0.remainingUnits > 0 }
    }
    
    // Получить остатки, которые скоро истекут (в течение недели)
    var expiringSoonBalances: [ClientDrugBalance] {
        return clientDrugBalances.filter { 
            $0.daysUntilExpiry <= 7 && $0.daysUntilExpiry > 0 && 
            $0.isActive && $0.remainingUnits > 0 
        }
    }

    // MARK: - Sample Data Loading
    private func loadSampleData() {
        NSLog("📊 AdminViewModel.loadSampleData() начинается")
        
        // Загружаем услуги из прайса
        loadProceduresFromPriceList()
        
        // Загружаем препараты на склад
        loadStockItemsFromPriceList()
        
        NSLog("✅ AdminViewModel.loadSampleData() завершен")
    }
    
    // MARK: - Загрузка услуг из прайса
    private func loadProceduresFromPriceList() {
        var categories: [ProcedureCategory] = []
        
        // 1. ЗБІЛЬШЕННЯ ГУБ
        let lipAugmentationZones = [
            ProcedureZone(name: "Губи", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "Juvederm Ultra 3", volume: "1ml", procedurePrice: 7000),
                ZonePreparation(stockItemId: UUID(), displayName: "Juvederm UI.Smile", volume: "0.55ml", procedurePrice: 5000),
                ZonePreparation(stockItemId: UUID(), displayName: "Juvederm Volift", volume: "1ml", procedurePrice: 8000),
                ZonePreparation(stockItemId: UUID(), displayName: "Juvederm Vol.Retouch", volume: "0.55ml", procedurePrice: 6000),
                ZonePreparation(stockItemId: UUID(), displayName: "Belotero INTENSE", volume: "1ml", procedurePrice: 7500),
                ZonePreparation(stockItemId: UUID(), displayName: "Belotero Lips", volume: "0.6ml", procedurePrice: 6000),
                ZonePreparation(stockItemId: UUID(), displayName: "Teosyal RHA 3", volume: "1ml", procedurePrice: 7500),
                ZonePreparation(stockItemId: UUID(), displayName: "Teosyal RHA Kiss", volume: "0.7ml", procedurePrice: 6000),
                ZonePreparation(stockItemId: UUID(), displayName: "Stylage M", volume: "1ml", procedurePrice: 5500),
                ZonePreparation(stockItemId: UUID(), displayName: "Stylage L", volume: "1ml", procedurePrice: 6500),
                ZonePreparation(stockItemId: UUID(), displayName: "Saypha", volume: "1ml", procedurePrice: 6000),
                ZonePreparation(stockItemId: UUID(), displayName: "Aessoa Deep", volume: "1ml", procedurePrice: 5000),
                ZonePreparation(stockItemId: UUID(), displayName: "Neuramis Deep", volume: "1ml", procedurePrice: 4500)
            ], baseDuration: 45)
        ]
        categories.append(ProcedureCategory(name: "Збільшення губ", description: "Корекція та збільшення об'єму губ", zones: lipAugmentationZones, usesUnits: false))
        
        // 2. КОНТУРИНГ ОБЛИЧЧЯ
        let facialContouring = [
            ProcedureZone(name: "Вилиці/кути/підборіддя/носогубна складка/носослізна борозна", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "Juvederm Ultra 4", volume: "1ml", procedurePrice: 7000),
                ZonePreparation(stockItemId: UUID(), displayName: "Juvederm Voluma", volume: "1ml", procedurePrice: 8000),
                ZonePreparation(stockItemId: UUID(), displayName: "Juvederm Volux", volume: "1ml", procedurePrice: 8500),
                ZonePreparation(stockItemId: UUID(), displayName: "Stylage XL", volume: "1ml", procedurePrice: 7000),
                ZonePreparation(stockItemId: UUID(), displayName: "Stylage XXL", volume: "1ml", procedurePrice: 7500),
                ZonePreparation(stockItemId: UUID(), displayName: "Saypha Volume", volume: "1ml", procedurePrice: 6000),
                ZonePreparation(stockItemId: UUID(), displayName: "Saypha Volume+", volume: "1ml", procedurePrice: 6500),
                ZonePreparation(stockItemId: UUID(), displayName: "Aessoa Global", volume: "1ml", procedurePrice: 5000),
                ZonePreparation(stockItemId: UUID(), displayName: "Neuramis Volume", volume: "1ml", procedurePrice: 4500),
                ZonePreparation(stockItemId: UUID(), displayName: "Teosyal Redensity II", volume: "1ml", procedurePrice: 7000),
                ZonePreparation(stockItemId: UUID(), displayName: "Розчинення філерів (гіалуронідаза)", volume: "1ml", procedurePrice: 1800)
            ], baseDuration: 60)
        ]
        categories.append(ProcedureCategory(name: "Контуринг обличчя", description: "Корекція та створення об'єму обличчя", zones: facialContouring, usesUnits: false))
        
        // 3. БОТУЛІНОТЕРАПІЯ  
        let botoxZones = [
            ProcedureZone(name: "Міжбрів'я", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "MEDYTOXIN", volume: "100 од", procedurePrice: 1800),
                ZonePreparation(stockItemId: UUID(), displayName: "DYSPORT", volume: "300 од", procedurePrice: 2500)
            ], baseDuration: 20),
            ProcedureZone(name: "Лоб + міжбрів'я", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "MEDYTOXIN", volume: "100 од", procedurePrice: 3500),
                ZonePreparation(stockItemId: UUID(), displayName: "DYSPORT", volume: "300 од", procedurePrice: 4800)
            ], baseDuration: 30),
            ProcedureZone(name: "Очі (гусячі лапки)", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "MEDYTOXIN", volume: "100 од", procedurePrice: 1800),
                ZonePreparation(stockItemId: UUID(), displayName: "DYSPORT", volume: "300 од", procedurePrice: 2500)
            ], baseDuration: 15),
            ProcedureZone(name: "Зморшки носа (кролячі)", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "MEDYTOXIN", volume: "100 од", procedurePrice: 1000),
                ZonePreparation(stockItemId: UUID(), displayName: "DYSPORT", volume: "300 од", procedurePrice: 1500)
            ], baseDuration: 10),
            ProcedureZone(name: "Кисетні зморшки & корекція", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "MEDYTOXIN", volume: "100 од", procedurePrice: 1000),
                ZonePreparation(stockItemId: UUID(), displayName: "DYSPORT", volume: "300 од", procedurePrice: 1500)
            ], baseDuration: 10),
            ProcedureZone(name: "Верхньої губи", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "MEDYTOXIN", volume: "100 од", procedurePrice: 1500),
                ZonePreparation(stockItemId: UUID(), displayName: "DYSPORT", volume: "300 од", procedurePrice: 2000)
            ], baseDuration: 10),
            ProcedureZone(name: "Гінгівальна (ясенна) посмішка", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "MEDYTOXIN", volume: "100 од", procedurePrice: 1500),
                ZonePreparation(stockItemId: UUID(), displayName: "DYSPORT", volume: "300 од", procedurePrice: 2000)
            ], baseDuration: 15),
            ProcedureZone(name: "ДАО (підняття кутиків рота)", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "MEDYTOXIN", volume: "100 од", procedurePrice: 1000),
                ZonePreparation(stockItemId: UUID(), displayName: "DYSPORT", volume: "300 од", procedurePrice: 1500)
            ], baseDuration: 10),
            ProcedureZone(name: "Підборіддя", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "MEDYTOXIN", volume: "100 од", procedurePrice: 1000),
                ZonePreparation(stockItemId: UUID(), displayName: "DYSPORT", volume: "300 од", procedurePrice: 1500)
            ], baseDuration: 10),
            ProcedureZone(name: "Платизма (шия)", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "MEDYTOXIN", volume: "100 од", procedurePrice: 4000),
                ZonePreparation(stockItemId: UUID(), displayName: "DYSPORT", volume: "300 од", procedurePrice: 6000)
            ], baseDuration: 30),
            ProcedureZone(name: "Гіпергідроз (підвищене потовиділення) пахви/долоні/стопи", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "MEDYTOXIN", volume: "100 од", procedurePrice: 6000),
                ZonePreparation(stockItemId: UUID(), displayName: "DYSPORT", volume: "300 од", procedurePrice: 9000)
            ], baseDuration: 45)
        ]
        categories.append(ProcedureCategory(name: "Ботулінотерапія", description: "Ін'єкції ботулотоксину. Для чоловіків +30% від вартості", zones: botoxZones, usesUnits: true))
        
        // 4. БЛАШИНГ
        let blanchingZones = [
            ProcedureZone(name: "Поверхневе заповнення глибоких зморшок та заломів", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "Belotero SOFT", volume: "1ml", procedurePrice: 6500),
                ZonePreparation(stockItemId: UUID(), displayName: "Belotero BALANCE", volume: "1ml", procedurePrice: 7000)
            ], baseDuration: 45)
        ]
        categories.append(ProcedureCategory(name: "Блашинг", description: "Поверхневе заповнення глибоких зморшок та заломів", zones: blanchingZones, usesUnits: false))
        
        // 5. МІКРОГОЛКОВИЙ RF-ЛІФТИНГ
        let rfLiftingZones = [
            ProcedureZone(name: "Обличчя", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "RF-ліфтинг обличчя", volume: "", procedurePrice: 5500)
            ], baseDuration: 60),
            ProcedureZone(name: "Обличчя + шия", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "RF-ліфтинг обличчя + шия", volume: "", procedurePrice: 6500)
            ], baseDuration: 90),
            ProcedureZone(name: "Обличчя + шия + декольте", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "RF-ліфтинг обличчя + шия + декольте", volume: "", procedurePrice: 8000)
            ], baseDuration: 120),
            ProcedureZone(name: "Фракційна мезотерапія", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "DERMAPEN", volume: "", procedurePrice: 1600)
            ], baseDuration: 90)
        ]
        categories.append(ProcedureCategory(name: "Мікроголковий RF-ліфтинг", description: "Апаратна косметологія для омолодження", zones: rfLiftingZones, usesUnits: false))
        
        // 6. БІОРЕВІТАЛІЗАЦІЯ/БІОРЕПАРАЦІЯ/ПОЛІНУКЛЕОТИДИ
        let biorevitalizationZones = [
            ProcedureZone(name: "Біоревіталізація обличчя", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "IUSE Skin Booster", volume: "2ml", procedurePrice: 3500),
                ZonePreparation(stockItemId: UUID(), displayName: "Retyline Skin Booster", volume: "1ml", procedurePrice: 5000),
                ZonePreparation(stockItemId: UUID(), displayName: "Juvederm Volite", volume: "1ml", procedurePrice: 8000),
                ZonePreparation(stockItemId: UUID(), displayName: "RRS Long Lasting", volume: "3ml", procedurePrice: 6000),
                ZonePreparation(stockItemId: UUID(), displayName: "Vitaran", volume: "1ml", procedurePrice: 3500),
                ZonePreparation(stockItemId: UUID(), displayName: "Vitaran", volume: "2ml", procedurePrice: 5500),
                ZonePreparation(stockItemId: UUID(), displayName: "Vitaran Whitening & Anti-Age", volume: "2ml", procedurePrice: 5500),
                ZonePreparation(stockItemId: UUID(), displayName: "Rejuran S", volume: "1ml", procedurePrice: 3500),
                ZonePreparation(stockItemId: UUID(), displayName: "Rejuran HB+", volume: "1ml", procedurePrice: 4000),
                ZonePreparation(stockItemId: UUID(), displayName: "Rejuran Healer", volume: "2ml", procedurePrice: 6000),
                ZonePreparation(stockItemId: UUID(), displayName: "Plenhyage XL", volume: "2ml", procedurePrice: 6500)
            ], baseDuration: 60),
            ProcedureZone(name: "Зона навколо очей", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "RRS HA Eyes", volume: "1.5ml", procedurePrice: 1500),
                ZonePreparation(stockItemId: UUID(), displayName: "Jalupro Young Eye", volume: "1ml", procedurePrice: 5500),
                ZonePreparation(stockItemId: UUID(), displayName: "Twac Eyes", volume: "1ml", procedurePrice: 3500),
                ZonePreparation(stockItemId: UUID(), displayName: "Rejuran I", volume: "1ml", procedurePrice: 3500),
                ZonePreparation(stockItemId: UUID(), displayName: "Vitatan Tox Eye & Face Collagen", volume: "2ml", procedurePrice: 5500)
            ], baseDuration: 45),
            ProcedureZone(name: "Волосиста частина голови", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "IUSE HAIR (пілінг + мезо)", volume: "8ml", procedurePrice: 4000),
                ZonePreparation(stockItemId: UUID(), displayName: "DR. CYJ Hair Filler", volume: "1ml", procedurePrice: 4000),
                ZonePreparation(stockItemId: UUID(), displayName: "Plinest Hair", volume: "2ml", procedurePrice: 5000)
            ], baseDuration: 90)
        ]
        categories.append(ProcedureCategory(name: "Біоревіталізація/Біорепарація/Полінуклеотиди", description: "Зволоження та відновлення шкіри", zones: biorevitalizationZones, usesUnits: false))
        
        // 7. КОНСУЛЬТАЦІЇ
        let consultationZones = [
            ProcedureZone(name: "Консультації", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "Косметологічна консультація", volume: "", procedurePrice: 500),
                ZonePreparation(stockItemId: UUID(), displayName: "Консультація з приводу лікування акне первинна", volume: "", procedurePrice: 800),
                ZonePreparation(stockItemId: UUID(), displayName: "Консультація з приводу лікування акне повторна", volume: "", procedurePrice: 400)
            ], baseDuration: 30)
        ]
        categories.append(ProcedureCategory(name: "Консультації", description: "Косметологічні консультації (підбір домашнього догляду та услуг)", zones: consultationZones, usesUnits: false))
        
        // 8. ДОГЛЯДОВІ ПРОЦЕДУРИ  
        let facialCareZones = [
            ProcedureZone(name: "Чистка обличчя", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "Чистка обличчя", volume: "", procedurePrice: 1300),
                ZonePreparation(stockItemId: UUID(), displayName: "Чистка обличчя з пілінгом", volume: "", procedurePrice: 1500),
                ZonePreparation(stockItemId: UUID(), displayName: "Чистка обличчя з ревіталізуючим пілінгом", volume: "", procedurePrice: 1700),
                ZonePreparation(stockItemId: UUID(), displayName: "Чистка обличчя ZO Skin Health зі стимулюючим пілінгом", volume: "", procedurePrice: 2000)
            ], baseDuration: 90),
            ProcedureZone(name: "Професійні догляди", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "Догляд \"Вогонь & Лід\" IS CLINICAL", volume: "", procedurePrice: 2000),
                ZonePreparation(stockItemId: UUID(), displayName: "ZO Skin Health \"Ультразволоження\"", volume: "", procedurePrice: 2000),
                ZonePreparation(stockItemId: UUID(), displayName: "ZO Skin Health \"Терапія акне + контроль жирності\"", volume: "", procedurePrice: 2000),
                ZonePreparation(stockItemId: UUID(), displayName: "Монодозні догляди CASMARA", volume: "", procedurePrice: 2000)
            ], baseDuration: 120)
        ]
        categories.append(ProcedureCategory(name: "Доглядові услуги", description: "Професійний догляд за шкірою", zones: facialCareZones, usesUnits: false))
        
        // 9. ЛІПОЛІТИКИ
        let lipolyticsZones = [
            ProcedureZone(name: "Локальне схуднення", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "PB Serum ТРІАДА", volume: "15ml", procedurePrice: 3500),
                ZonePreparation(stockItemId: UUID(), displayName: "Light Fit", volume: "2ml", procedurePrice: 1500),
                ZonePreparation(stockItemId: UUID(), displayName: "Lipo X", volume: "10ml", procedurePrice: 4000)
            ], baseDuration: 45)
        ]
        categories.append(ProcedureCategory(name: "Ліполітики", description: "Розщеплення жирових відкладень", zones: lipolyticsZones, usesUnits: false))
        
        // 10. ПІЛІНГИ
        let peelingZones = [
            ProcedureZone(name: "Поверхневі пілінги", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "Азелаїновий пілінг", volume: "", procedurePrice: 900),
                ZonePreparation(stockItemId: UUID(), displayName: "Мигдалевий пілінг", volume: "", procedurePrice: 900),
                ZonePreparation(stockItemId: UUID(), displayName: "Феруловий пілінг", volume: "", procedurePrice: 900)
            ], baseDuration: 60),
            ProcedureZone(name: "Поверхнево-серединні & серединні пілінги", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "Фотостаріння/гіперпігментація/розширені пори", volume: "", procedurePrice: 1300),
                ZonePreparation(stockItemId: UUID(), displayName: "Проблемна шкіра/акне/рубці постакне", volume: "", procedurePrice: 1300),
                ZonePreparation(stockItemId: UUID(), displayName: "Розацеа/дегідратація/зона навколо очей", volume: "", procedurePrice: 1300)
            ], baseDuration: 90),
            ProcedureZone(name: "Ревіталізуючі пілінги", preparations: [
                ZonePreparation(stockItemId: UUID(), displayName: "Kemikum", volume: "", procedurePrice: 1200),
                ZonePreparation(stockItemId: UUID(), displayName: "PRX-T 33", volume: "", procedurePrice: 1500),
                ZonePreparation(stockItemId: UUID(), displayName: "APPex", volume: "", procedurePrice: 1500),
                ZonePreparation(stockItemId: UUID(), displayName: "JALUPRO Glow Peel", volume: "", procedurePrice: 1500)
            ], baseDuration: 45)
        ]
        categories.append(ProcedureCategory(name: "Пілінги", description: "Хімічні пілінги різної глибини", zones: peelingZones, usesUnits: false))
        
        // Сохраняем категории
        self.procedureCategories = categories
        saveProcedureCategories()
        
        NSLog("✅ Загружено \(categories.count) категорий услуг из прайса")
    }
    
    // MARK: - Загрузка препаратов на склад
    private func loadStockItemsFromPriceList() {
        var stockItems: [StockItem] = []
        
        // ФИЛЕРЫ ДЛЯ ГУБ
        stockItems.append(StockItem(name: "Juvederm Ultra 3", unitType: .syringes, unitsInPackage: 1, purchasePrice: 5500))
        stockItems.append(StockItem(name: "Juvederm UI.Smile", unitType: .syringes, unitsInPackage: 1, purchasePrice: 4000))
        stockItems.append(StockItem(name: "Juvederm Volift", unitType: .syringes, unitsInPackage: 1, purchasePrice: 6500))
        stockItems.append(StockItem(name: "Juvederm Vol.Retouch", unitType: .syringes, unitsInPackage: 1, purchasePrice: 4500))
        stockItems.append(StockItem(name: "Belotero INTENSE", unitType: .syringes, unitsInPackage: 1, purchasePrice: 6000))
        stockItems.append(StockItem(name: "Belotero Lips", unitType: .syringes, unitsInPackage: 1, purchasePrice: 4500))
        stockItems.append(StockItem(name: "Teosyal RHA 3", unitType: .syringes, unitsInPackage: 1, purchasePrice: 6000))
        stockItems.append(StockItem(name: "Teosyal RHA Kiss", unitType: .syringes, unitsInPackage: 1, purchasePrice: 4500))
        stockItems.append(StockItem(name: "Stylage M", unitType: .syringes, unitsInPackage: 1, purchasePrice: 4000))
        stockItems.append(StockItem(name: "Stylage L", unitType: .syringes, unitsInPackage: 1, purchasePrice: 5000))
        stockItems.append(StockItem(name: "Saypha", unitType: .syringes, unitsInPackage: 1, purchasePrice: 4500))
        stockItems.append(StockItem(name: "Aessoa Deep", unitType: .syringes, unitsInPackage: 1, purchasePrice: 3500))
        stockItems.append(StockItem(name: "Neuramis Deep", unitType: .syringes, unitsInPackage: 1, purchasePrice: 3000))
        
        // ФИЛЕРЫ ДЛЯ КОНТУРИНГА
        stockItems.append(StockItem(name: "Juvederm Ultra 4", unitType: .syringes, unitsInPackage: 1, purchasePrice: 5500))
        stockItems.append(StockItem(name: "Juvederm Voluma", unitType: .syringes, unitsInPackage: 1, purchasePrice: 6500))
        stockItems.append(StockItem(name: "Juvederm Volux", unitType: .syringes, unitsInPackage: 1, purchasePrice: 7000))
        stockItems.append(StockItem(name: "Stylage XL", unitType: .syringes, unitsInPackage: 1, purchasePrice: 5500))
        stockItems.append(StockItem(name: "Stylage XXL", unitType: .syringes, unitsInPackage: 1, purchasePrice: 6000))
        stockItems.append(StockItem(name: "Saypha Volume", unitType: .syringes, unitsInPackage: 1, purchasePrice: 4500))
        stockItems.append(StockItem(name: "Saypha Volume+", unitType: .syringes, unitsInPackage: 1, purchasePrice: 5000))
        stockItems.append(StockItem(name: "Aessoa Global", unitType: .syringes, unitsInPackage: 1, purchasePrice: 3500))
        stockItems.append(StockItem(name: "Neuramis Volume", unitType: .syringes, unitsInPackage: 1, purchasePrice: 3000))
        stockItems.append(StockItem(name: "Teosyal Redensity II", unitType: .syringes, unitsInPackage: 1, purchasePrice: 5500))
        stockItems.append(StockItem(name: "Розчинення філерів (гіалуронідаза)", unitType: .bottles, unitsInPackage: 1, purchasePrice: 1200))
        
        // БОТОКС
        stockItems.append(StockItem(name: "MEDYTOXIN", unitType: .units, unitsInPackage: 100, purchasePrice: 2800))
        stockItems.append(StockItem(name: "DYSPORT", unitType: .units, unitsInPackage: 300, purchasePrice: 4500))
        
        // БЛАШИНГ
        stockItems.append(StockItem(name: "Belotero SOFT", unitType: .syringes, unitsInPackage: 1, purchasePrice: 5000))
        stockItems.append(StockItem(name: "Belotero BALANCE", unitType: .syringes, unitsInPackage: 1, purchasePrice: 5500))
        
        // ПІЛІНГИ
        stockItems.append(StockItem(name: "Азелаїновий пілінг", unitType: .bottles, unitsInPackage: 1, purchasePrice: 600))
        stockItems.append(StockItem(name: "Мигдалевий пілінг", unitType: .bottles, unitsInPackage: 1, purchasePrice: 600))
        stockItems.append(StockItem(name: "Феруловий пілінг", unitType: .bottles, unitsInPackage: 1, purchasePrice: 600))
        stockItems.append(StockItem(name: "TCA пілінг", unitType: .bottles, unitsInPackage: 1, purchasePrice: 900))
        stockItems.append(StockItem(name: "Гліколевий пілінг", unitType: .bottles, unitsInPackage: 1, purchasePrice: 900))
        stockItems.append(StockItem(name: "Kemikum", unitType: .pieces, unitsInPackage: 1, purchasePrice: 800))
        stockItems.append(StockItem(name: "PRX-T 33", unitType: .pieces, unitsInPackage: 1, purchasePrice: 1000))
        stockItems.append(StockItem(name: "APPex", unitType: .pieces, unitsInPackage: 1, purchasePrice: 1000))
        stockItems.append(StockItem(name: "JALUPRO Glow Peel", unitType: .pieces, unitsInPackage: 1, purchasePrice: 1000))
        
        // БИОРЕВИТАЛИЗАЦИЯ
        stockItems.append(StockItem(name: "IUSE Skin Booster", unitType: .syringes, unitsInPackage: 2, purchasePrice: 2500))
        stockItems.append(StockItem(name: "Retyline Skin Booster", unitType: .syringes, unitsInPackage: 1, purchasePrice: 3500))
        stockItems.append(StockItem(name: "Juvederm Volite", unitType: .syringes, unitsInPackage: 1, purchasePrice: 6000))
        stockItems.append(StockItem(name: "RRS Long Lasting", unitType: .bottles, unitsInPackage: 3, purchasePrice: 4000))
        stockItems.append(StockItem(name: "Vitaran", unitType: .syringes, unitsInPackage: 1, purchasePrice: 2500))
        stockItems.append(StockItem(name: "Vitaran 2ml", unitType: .syringes, unitsInPackage: 2, purchasePrice: 4000))
        stockItems.append(StockItem(name: "Vitaran Whitening & Anti-Age", unitType: .syringes, unitsInPackage: 2, purchasePrice: 4000))
        stockItems.append(StockItem(name: "Rejuran S", unitType: .syringes, unitsInPackage: 1, purchasePrice: 2500))
        stockItems.append(StockItem(name: "Rejuran HB+", unitType: .syringes, unitsInPackage: 1, purchasePrice: 3000))
        stockItems.append(StockItem(name: "Rejuran Healer", unitType: .syringes, unitsInPackage: 2, purchasePrice: 4500))
        stockItems.append(StockItem(name: "Plenhyage XL", unitType: .syringes, unitsInPackage: 2, purchasePrice: 5000))
        
        // ЗОНА НАВКОЛО ОЧЕЙ
        stockItems.append(StockItem(name: "RRS HA Eyes", unitType: .bottles, unitsInPackage: 1, purchasePrice: 1000))
        stockItems.append(StockItem(name: "Jalupro Young Eye", unitType: .syringes, unitsInPackage: 1, purchasePrice: 4000))
        stockItems.append(StockItem(name: "Twac Eyes", unitType: .syringes, unitsInPackage: 1, purchasePrice: 2500))
        stockItems.append(StockItem(name: "Rejuran I", unitType: .syringes, unitsInPackage: 1, purchasePrice: 2500))
        stockItems.append(StockItem(name: "Vitatan Tox Eye & Face Collagen", unitType: .syringes, unitsInPackage: 2, purchasePrice: 4000))
        
        // ВОЛОСЫ
        stockItems.append(StockItem(name: "IUSE HAIR", unitType: .pieces, unitsInPackage: 8, purchasePrice: 3000))
        stockItems.append(StockItem(name: "DR. CYJ Hair Filler", unitType: .syringes, unitsInPackage: 1, purchasePrice: 3000))
        stockItems.append(StockItem(name: "Plinest Hair", unitType: .syringes, unitsInPackage: 2, purchasePrice: 3500))
        
        // ЛИПОЛИТИКИ
        stockItems.append(StockItem(name: "PB Serum ТРІАДА", unitType: .bottles, unitsInPackage: 15, purchasePrice: 2500))
        stockItems.append(StockItem(name: "Light Fit", unitType: .syringes, unitsInPackage: 2, purchasePrice: 1000))
        stockItems.append(StockItem(name: "Lipo X", unitType: .bottles, unitsInPackage: 10, purchasePrice: 3000))
        
        // УСЛУГИ БЕЗ ПРЕПАРАТОВ
        stockItems.append(StockItem(name: "RF-ліфтинг обличчя", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "RF-ліфтинг обличчя + шия", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "RF-ліфтинг обличчя + шия + декольте", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "DERMAPEN", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "Косметологічна консультація", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "Консультація акне первинна", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "Консультація акне повторна", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "Чистка обличчя", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "Чистка обличчя з пілінгом", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "Чистка обличчя з ревіталізуючим пілінгом", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "Чистка обличчя ZO Skin Health", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "Догляд \"Вогонь & Лід\" IS CLINICAL", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "ZO Skin Health \"Ультразволоження\"", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "ZO Skin Health \"Терапія акне\"", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        stockItems.append(StockItem(name: "Монодозні догляди CASMARA", unitType: .pieces, unitsInPackage: 1, purchasePrice: 0))
        
        // Сохраняем товары на склад
        self.stockItems = stockItems
        saveData()
        
        NSLog("✅ Загружено \(stockItems.count) препаратов на склад из прайса")
    }
    
    // MARK: - Public Methods for Price List
    
    /// Принудительная загрузка данных из прайса (затирает существующие данные)
    @MainActor
    func loadDataFromPriceList() {
        NSLog("🔄 Принудительная загрузка данных из прайса")
        
        // Очищаем существующие данные
        procedureCategories.removeAll()
        stockItems.removeAll()
        
        // Загружаем новые данные
        loadSampleData()
        
        NSLog("✅ Данные из прайса загружены")
    }
    
    // MARK: - Связь препаратов с услугами
    
    /// Связывает препарат с выбранными категориями услуг
    @MainActor
    func linkStockItemToProcedures(_ stockItemId: UUID, _ categoryIds: Set<UUID>) {
        NSLog("🔗 AdminViewModel.linkStockItemToProcedures() начинается")
        NSLog("📦 StockItem ID: \(stockItemId)")
        NSLog("📋 Категории: \(categoryIds)")
        
        guard let stockItem = stockItems.first(where: { $0.id == stockItemId }) else {
            NSLog("❌ StockItem с ID \(stockItemId) не найден")
            return
        }
        
        NSLog("✅ Найден препарат: \(stockItem.name)")
        
        // Для каждой выбранной категории
        for categoryId in categoryIds {
            guard let categoryIndex = procedureCategories.firstIndex(where: { $0.id == categoryId }) else {
                NSLog("❌ Категория с ID \(categoryId) не найдена")
                continue
            }
            
            let category = procedureCategories[categoryIndex]
            NSLog("🎯 Обрабатываем категорию: \(category.name)")
            
            // Добавляем препарат во все зоны этой категории
            for zoneIndex in 0..<procedureCategories[categoryIndex].zones.count {
                let zoneName = procedureCategories[categoryIndex].zones[zoneIndex].name
                NSLog("📍 Добавляем препарат в зону: \(zoneName)")
                
                // Проверяем, нет ли уже такого препарата в зоне
                let existingPreparation = procedureCategories[categoryIndex].zones[zoneIndex].preparations.first { prep in
                    prep.stockItemId == stockItemId
                }
                
                if existingPreparation == nil {
                    // Создаем ZonePreparation
                    let zonePreparation = ZonePreparation(
                        stockItemId: stockItemId,
                        displayName: stockItem.name,
                        volume: stockItem.unitType == .syringes ? "1ml" : "\(stockItem.unitsInPackage) \(stockItem.unitType.displayName)",
                        notes: "",
                        procedurePrice: 0  // Цена будет устанавливаться пользователем
                    )
                    
                    // Добавляем в зону
                    procedureCategories[categoryIndex].zones[zoneIndex].preparations.append(zonePreparation)
                    NSLog("✅ Препарат добавлен в зону \(zoneName)")
                } else {
                    NSLog("⚠️ Препарат уже существует в зоне \(zoneName)")
                }
            }
        }
        
        // Сохраняем изменения
        saveProcedureCategories()
        NSLog("💾 Изменения сохранены")
        NSLog("🎉 AdminViewModel.linkStockItemToProcedures() завершен успешно")
    }
    
    // MARK: - Сохранение цены для зоны и препарата
    
    /// Сохраняет цену для препарата в конкретной зоне
    @MainActor
    func savePriceForZonePreparation(categoryId: UUID, zoneId: UUID, preparationId: UUID, price: Double) {
        NSLog("💰 Сохранение цены \(price) для препарата в зоне")
        
        // Найти категорию
        guard let categoryIndex = procedureCategories.firstIndex(where: { $0.id == categoryId }) else {
            NSLog("❌ Категория не найдена")
            return
        }
        
        // Найти зону
        guard let zoneIndex = procedureCategories[categoryIndex].zones.firstIndex(where: { $0.id == zoneId }) else {
            NSLog("❌ Зона не найдена")
            return
        }
        
        // Найти препарат
        guard let prepIndex = procedureCategories[categoryIndex].zones[zoneIndex].preparations.firstIndex(where: { $0.id == preparationId }) else {
            NSLog("❌ Препарат не найден")
            return
        }
        
        // Сохранить цену
        procedureCategories[categoryIndex].zones[zoneIndex].preparations[prepIndex].procedurePrice = price
        
        // Сохранить изменения
        saveProcedureCategories()
        
        NSLog("✅ Цена сохранена: \(price) грн")
    }
    
    // MARK: - Склад препаратов
    
    // MARK: - Data Restoration
    private func handleDataRestored() {
        print("🔄 AdminViewModel: Данные восстановлены из резервной копии")
        
        // Принудительно очищаем и перезагружаем все данные из локального хранилища
        Task { @MainActor in
            // Сначала очищаем текущие данные
            self.zones = []
            self.procedureCategories = []
            self.stockItems = []
            self.stockTransactions = []
            self.clientDrugBalances = []
            self.clientBalanceTransactions = []
            
            // Небольшая задержка для завершения операций очистки
            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1 секунды
            
            // Принудительно перезагружаем все данные
            loadAllData()
            print("📊 AdminViewModel: Все данные принудительно очищены и обновлены после восстановления")
        }
    }
} 
