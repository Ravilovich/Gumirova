//
//  AdminViewModel.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 01.07.2025.
//

import SwiftUI
import UIKit

extension Notification.Name {
    static let dataCleared = Notification.Name("dataCleared")
}

class AdminViewModel: ObservableObject {
    @Published var zones: [Zone] = []
    @Published var procedureCategories: [ProcedureCategory] = []
    
    // Backup/Restore
    @Published var lastBackupDate: Date?
    @Published var autoBackupEnabled: Bool = true
    
    // Склад препаратов
    @Published var stockItems: [StockItem] = []
    @Published var stockTransactions: [StockTransaction] = []
    
    init() {
        // Не загружаем данные в init - это может вызвать deadlock
        // Загрузка будет происходить при первом onAppear в View
    }
    
    func loadDataIfNeeded() {
        // Загружаем данные только если они еще не загружены
        guard zones.isEmpty && procedureCategories.isEmpty else { return }
        loadAllData()
    }
    
    private func loadAllData() {
        self.zones = DataService.shared.loadZones()
        self.procedureCategories = DataService.shared.loadProcedureCategories()
                
        // Если данных нет, создаем базовые зоны
        if zones.isEmpty {
            zones = [Zone(name: "Основний кабінет", address: "")]
            saveZones()
        }
        
        // Если категорий процедур нет, предлагаем импорт из прайса
        if procedureCategories.isEmpty {
            setupProceduresFromPriceList()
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
            
            // 2. Восстанавливаем категории процедур
            if let categoriesString = backupDict["procedureCategories"] as? String,
               let categoriesData = Data(base64Encoded: categoriesString) {
                if let restoredCategories = try? JSONDecoder().decode([ProcedureCategory].self, from: categoriesData) {
                    procedureCategories = restoredCategories
                    saveProcedureCategories()
                    print("✅ Відновлено категорії процедур: \(procedureCategories.count) шт.")
                    restoredCount += 1
                }
            } else if let categoriesData = backupDict["procedureCategories"] as? Data {
                // Обратная совместимость со старыми копиями
                if let restoredCategories = try? JSONDecoder().decode([ProcedureCategory].self, from: categoriesData) {
                    procedureCategories = restoredCategories
                    saveProcedureCategories()
                    print("✅ Відновлено категорії процедур: \(procedureCategories.count) шт.")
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
            print("📅 Автоматична резервна копія: категорії процедур (\(procedureCategories.count) шт.)")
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
        
        // 2. Сохраняем категории процедур
        if let categoriesData = try? JSONEncoder().encode(procedureCategories) {
            backupData["procedureCategories"] = categoriesData.base64EncodedString()
            print("💾 Категорії процедур добавлены в резервную копию: \(procedureCategories.count) шт.")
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
        // Сохраняем все данные склада и процедур
        saveProcedureCategories()
        // Можно добавить сохранение других данных при необходимости
    }
    
    func addProcedureCategory(_ category: ProcedureCategory) {
        procedureCategories.append(category)
        saveProcedureCategories()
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
    
    // MARK: - Price List Import (NEW)
    func setupProceduresFromPriceList() {
        print("🚀 Імпортуємо процедури з прайсу...")
        
        var categories: [ProcedureCategory] = []
        
        // 1. Ботулінотерапія
        let botoxCategory = createBotoxCategory()
        categories.append(botoxCategory)
        
        // 2. Збільшення губ
        let lipsCategory = createLipsCategory()
        categories.append(lipsCategory)
        
        // 3. Контурна пластика (Філери)
        let contoursCategory = createContoursCategory()
        categories.append(contoursCategory)
        
        // 4. Біоревіталізація
        let biorevitalizationCategory = createBiorevitalizationCategory()
        categories.append(biorevitalizationCategory)
        
        // 5. Пілінги
        let peelsCategory = createPeelsCategory()
        categories.append(peelsCategory)
        
        // 6. RF-ліфтинг
        let rfLiftingCategory = createRFLiftingCategory()
        categories.append(rfLiftingCategory)
        
        // 7. Ліполітики
        let lipolyticsCategory = createLipolyticsCategory()
        categories.append(lipolyticsCategory)
        
        // 8. Доглядові процедури
        let careCategory = createCareCategory()
        categories.append(careCategory)
        
        // 9. Консультації
        let consultationCategory = createConsultationCategory()
        categories.append(consultationCategory)
        
        // Сохраняем все категории
        self.procedureCategories = categories
        saveProcedureCategories()
        
        print("✅ Імпортовано \(categories.count) категорій процедур:")
        for category in categories {
            print("   - \(category.name) (\(category.zones.count) зон)")
        }
    }
    
    private func createBotoxCategory() -> ProcedureCategory {
        let medytoxin = ZonePreparation(name: "MEDYTOXIN", volume: "", purchasePrice: 900, sellingPrice: 1800, supplier: "Корея")
        let dysport = ZonePreparation(name: "DYSPORT", volume: "", purchasePrice: 1250, sellingPrice: 2500, supplier: "Франція")
        
        let zones = [
            ProcedureZone(name: "Міжбрів'я", preparations: [medytoxin, dysport], baseDuration: 15),
            ProcedureZone(name: "Лоб+Міжбрів'я", preparations: [
                ZonePreparation(name: "MEDYTOXIN", volume: "", purchasePrice: 1750, sellingPrice: 3500, supplier: "Корея"),
                ZonePreparation(name: "DYSPORT", volume: "", purchasePrice: 2400, sellingPrice: 4800, supplier: "Франція")
            ], baseDuration: 25),
            ProcedureZone(name: "Очі \"гусячі лапки\"", preparations: [medytoxin, dysport], baseDuration: 15),
            ProcedureZone(name: "Зморщки носа \"кролячі\"", preparations: [
                ZonePreparation(name: "MEDYTOXIN", volume: "", purchasePrice: 500, sellingPrice: 1000, supplier: "Корея"),
                ZonePreparation(name: "DYSPORT", volume: "", purchasePrice: 750, sellingPrice: 1500, supplier: "Франція")
            ], baseDuration: 10),
            ProcedureZone(name: "Кисетні зморщки & корекція", preparations: [
                ZonePreparation(name: "MEDYTOXIN", volume: "", purchasePrice: 500, sellingPrice: 1000, supplier: "Корея"),
                ZonePreparation(name: "DYSPORT", volume: "", purchasePrice: 750, sellingPrice: 1500, supplier: "Франція")
            ], baseDuration: 10),
            ProcedureZone(name: "Гінгівальна (ясенна) посмішка", preparations: [
                ZonePreparation(name: "MEDYTOXIN", volume: "", purchasePrice: 750, sellingPrice: 1500, supplier: "Корея"),
                ZonePreparation(name: "DYSPORT", volume: "", purchasePrice: 1000, sellingPrice: 2000, supplier: "Франція")
            ], baseDuration: 15),
            ProcedureZone(name: "ДАО (підняття кутиків рота)", preparations: [
                ZonePreparation(name: "MEDYTOXIN", volume: "", purchasePrice: 500, sellingPrice: 1000, supplier: "Корея"),
                ZonePreparation(name: "DYSPORT", volume: "", purchasePrice: 750, sellingPrice: 1500, supplier: "Франція")
            ], baseDuration: 10),
            ProcedureZone(name: "Підборіддя", preparations: [
                ZonePreparation(name: "MEDYTOXIN", volume: "", purchasePrice: 500, sellingPrice: 1000, supplier: "Корея"),
                ZonePreparation(name: "DYSPORT", volume: "", purchasePrice: 750, sellingPrice: 1500, supplier: "Франція")
            ], baseDuration: 10),
            ProcedureZone(name: "Платизма (шия)", preparations: [
                ZonePreparation(name: "MEDYTOXIN", volume: "", purchasePrice: 2000, sellingPrice: 4000, supplier: "Корея"),
                ZonePreparation(name: "DYSPORT", volume: "", purchasePrice: 3000, sellingPrice: 6000, supplier: "Франція")
            ], baseDuration: 30),
            ProcedureZone(name: "Гіпергідроз (підвищене потовиділення)", preparations: [
                ZonePreparation(name: "MEDYTOXIN", volume: "", purchasePrice: 3000, sellingPrice: 6000, supplier: "Корея"),
                ZonePreparation(name: "DYSPORT", volume: "", purchasePrice: 4500, sellingPrice: 9000, supplier: "Франція")
            ], baseDuration: 45)
        ]
        
        return ProcedureCategory(name: "Ботулінотерапія", description: "Ін'єкції ботулотоксину для корекції мімічних зморщок", zones: zones)
    }
    
    private func createLipsCategory() -> ProcedureCategory {
        let zones = [
            ProcedureZone(name: "Губи", preparations: [
                ZonePreparation(name: "Juvederm Ultra 3", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Allergan"),
                ZonePreparation(name: "Juvederm Ultra 3", volume: "0.55мл", purchasePrice: 2500, sellingPrice: 5000, supplier: "Allergan"),
                ZonePreparation(name: "Juvederm Volift", volume: "1мл", purchasePrice: 4000, sellingPrice: 8000, supplier: "Allergan"),
                ZonePreparation(name: "Juvederm Volift", volume: "0.55мл", purchasePrice: 3000, sellingPrice: 6000, supplier: "Allergan"),
                ZonePreparation(name: "Belotero INTENSE", volume: "1мл", purchasePrice: 3750, sellingPrice: 7500, supplier: "Merz"),
                ZonePreparation(name: "Belotero INTENSE", volume: "0.6мл", purchasePrice: 3000, sellingPrice: 6000, supplier: "Merz"),
                ZonePreparation(name: "Teosyal RHA 3", volume: "1мл", purchasePrice: 3750, sellingPrice: 7500, supplier: "Teoxane"),
                ZonePreparation(name: "Teosyal RHA Kiss", volume: "0.7мл", purchasePrice: 3000, sellingPrice: 6000, supplier: "Teoxane"),
                ZonePreparation(name: "Stylage M", volume: "1мл", purchasePrice: 2750, sellingPrice: 5500, supplier: "Vivacy"),
                ZonePreparation(name: "Stylage L", volume: "1мл", purchasePrice: 3250, sellingPrice: 6500, supplier: "Vivacy"),
                ZonePreparation(name: "Saypha", volume: "1мл", purchasePrice: 3000, sellingPrice: 6000, supplier: "Croma"),
                ZonePreparation(name: "Aessoa Deep", volume: "1мл", purchasePrice: 2500, sellingPrice: 5000, supplier: "Humedix"),
                ZonePreparation(name: "Neuramis Deep", volume: "1мл", purchasePrice: 2250, sellingPrice: 4500, supplier: "Medytox")
            ], baseDuration: 60)
        ]
        
        return ProcedureCategory(name: "Збільшення губ", description: "Корекція форми та об'єму губ гіалуроновими філерами", zones: zones)
    }
    
    private func createContoursCategory() -> ProcedureCategory {
        let zones = [
            ProcedureZone(name: "Вилиці", preparations: [
                ZonePreparation(name: "Juvederm Ultra 4", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Allergan"),
                ZonePreparation(name: "Juvederm Voluma", volume: "1мл", purchasePrice: 4000, sellingPrice: 8000, supplier: "Allergan"),
                ZonePreparation(name: "Juvederm Volux", volume: "1мл", purchasePrice: 4250, sellingPrice: 8500, supplier: "Allergan"),
                ZonePreparation(name: "Stylage XL", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Vivacy"),
                ZonePreparation(name: "Stylage XXL", volume: "1мл", purchasePrice: 3750, sellingPrice: 7500, supplier: "Vivacy"),
                ZonePreparation(name: "Saypha Volume", volume: "1мл", purchasePrice: 3000, sellingPrice: 6000, supplier: "Croma"),
                ZonePreparation(name: "Saypha Volume+", volume: "1мл", purchasePrice: 3250, sellingPrice: 6500, supplier: "Croma"),
                ZonePreparation(name: "Aessoa Global", volume: "1мл", purchasePrice: 2500, sellingPrice: 5000, supplier: "Humedix"),
                ZonePreparation(name: "Neuramis Volume", volume: "1мл", purchasePrice: 2250, sellingPrice: 4500, supplier: "Medytox"),
                ZonePreparation(name: "Teosyal Redensity II", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Teoxane")
            ], baseDuration: 45),
            ProcedureZone(name: "Кути губ", preparations: [
                ZonePreparation(name: "Juvederm Ultra 4", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Allergan"),
                ZonePreparation(name: "Juvederm Voluma", volume: "1мл", purchasePrice: 4000, sellingPrice: 8000, supplier: "Allergan"),
                ZonePreparation(name: "Stylage XL", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Vivacy"),
                ZonePreparation(name: "Saypha Volume", volume: "1мл", purchasePrice: 3000, sellingPrice: 6000, supplier: "Croma"),
                ZonePreparation(name: "Aessoa Global", volume: "1мл", purchasePrice: 2500, sellingPrice: 5000, supplier: "Humedix"),
                ZonePreparation(name: "Neuramis Volume", volume: "1мл", purchasePrice: 2250, sellingPrice: 4500, supplier: "Medytox"),
                ZonePreparation(name: "Teosyal Redensity II", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Teoxane")
            ], baseDuration: 30),
            ProcedureZone(name: "Підборіддя", preparations: [
                ZonePreparation(name: "Juvederm Ultra 4", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Allergan"),
                ZonePreparation(name: "Juvederm Voluma", volume: "1мл", purchasePrice: 4000, sellingPrice: 8000, supplier: "Allergan"),
                ZonePreparation(name: "Stylage XL", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Vivacy"),
                ZonePreparation(name: "Saypha Volume", volume: "1мл", purchasePrice: 3000, sellingPrice: 6000, supplier: "Croma"),
                ZonePreparation(name: "Aessoa Global", volume: "1мл", purchasePrice: 2500, sellingPrice: 5000, supplier: "Humedix"),
                ZonePreparation(name: "Neuramis Volume", volume: "1мл", purchasePrice: 2250, sellingPrice: 4500, supplier: "Medytox"),
                ZonePreparation(name: "Teosyal Redensity II", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Teoxane")
            ], baseDuration: 30),
            ProcedureZone(name: "Носогубна складка", preparations: [
                ZonePreparation(name: "Juvederm Ultra 4", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Allergan"),
                ZonePreparation(name: "Juvederm Voluma", volume: "1мл", purchasePrice: 4000, sellingPrice: 8000, supplier: "Allergan"),
                ZonePreparation(name: "Stylage XL", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Vivacy"),
                ZonePreparation(name: "Saypha Volume", volume: "1мл", purchasePrice: 3000, sellingPrice: 6000, supplier: "Croma"),
                ZonePreparation(name: "Aessoa Global", volume: "1мл", purchasePrice: 2500, sellingPrice: 5000, supplier: "Humedix"),
                ZonePreparation(name: "Neuramis Volume", volume: "1мл", purchasePrice: 2250, sellingPrice: 4500, supplier: "Medytox"),
                ZonePreparation(name: "Teosyal Redensity II", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Teoxane")
            ], baseDuration: 30),
            ProcedureZone(name: "Носослізна борозна", preparations: [
                ZonePreparation(name: "Juvederm Ultra 4", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Allergan"),
                ZonePreparation(name: "Juvederm Voluma", volume: "1мл", purchasePrice: 4000, sellingPrice: 8000, supplier: "Allergan"),
                ZonePreparation(name: "Stylage XL", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Vivacy"),
                ZonePreparation(name: "Saypha Volume", volume: "1мл", purchasePrice: 3000, sellingPrice: 6000, supplier: "Croma"),
                ZonePreparation(name: "Aessoa Global", volume: "1мл", purchasePrice: 2500, sellingPrice: 5000, supplier: "Humedix"),
                ZonePreparation(name: "Neuramis Volume", volume: "1мл", purchasePrice: 2250, sellingPrice: 4500, supplier: "Medytox"),
                ZonePreparation(name: "Teosyal Redensity II", volume: "1мл", purchasePrice: 3500, sellingPrice: 7000, supplier: "Teoxane")
            ], baseDuration: 30)
        ]
        
        return ProcedureCategory(name: "Контурна пластика", description: "Корекція форми та об'єму обличчя філерами", zones: zones)
    }
    
    private func createBiorevitalizationCategory() -> ProcedureCategory {
        let zones = [
            ProcedureZone(name: "Обличчя", preparations: [
                ZonePreparation(name: "IUSE Skin Booster", volume: "2мл", purchasePrice: 1750, sellingPrice: 3500, supplier: "IUSE"),
                ZonePreparation(name: "Retyline Skin Booster", volume: "1мл", purchasePrice: 2500, sellingPrice: 5000, supplier: "Retyline"),
                ZonePreparation(name: "Juvederm Volite", volume: "1мл", purchasePrice: 4000, sellingPrice: 8000, supplier: "Allergan"),
                ZonePreparation(name: "RRS Long Lasting", volume: "3мл", purchasePrice: 3000, sellingPrice: 6000, supplier: "RRS"),
                ZonePreparation(name: "Vitaran", volume: "1мл", purchasePrice: 1750, sellingPrice: 3500, supplier: "Vitaran"),
                ZonePreparation(name: "Vitaran", volume: "2мл", purchasePrice: 2750, sellingPrice: 5500, supplier: "Vitaran"),
                ZonePreparation(name: "Vitaran Whitening & Anti-Age", volume: "2мл", purchasePrice: 2750, sellingPrice: 5500, supplier: "Vitaran"),
                ZonePreparation(name: "Rejuran S", volume: "1мл", purchasePrice: 1750, sellingPrice: 3500, supplier: "Rejuran"),
                ZonePreparation(name: "Rejuran HB+", volume: "1мл", purchasePrice: 2000, sellingPrice: 4000, supplier: "Rejuran"),
                ZonePreparation(name: "Rejuran Healer", volume: "2мл", purchasePrice: 3000, sellingPrice: 6000, supplier: "Rejuran"),
                ZonePreparation(name: "Plenhyage XL", volume: "2мл", purchasePrice: 3250, sellingPrice: 6500, supplier: "Plenhyage")
            ], baseDuration: 60),
            ProcedureZone(name: "Зона навколо очей", preparations: [
                ZonePreparation(name: "RRS HA Eyes", volume: "1.5мл", purchasePrice: 750, sellingPrice: 1500, supplier: "RRS"),
                ZonePreparation(name: "Jalupro Young Eye", volume: "1мл", purchasePrice: 2750, sellingPrice: 5500, supplier: "Jalupro"),
                ZonePreparation(name: "Twac Eyes", volume: "1мл", purchasePrice: 1750, sellingPrice: 3500, supplier: "Twac"),
                ZonePreparation(name: "Rejuran I", volume: "1мл", purchasePrice: 1750, sellingPrice: 3500, supplier: "Rejuran"),
                ZonePreparation(name: "Vitatan Tox Eye & Face Collagen", volume: "2мл", purchasePrice: 2750, sellingPrice: 5500, supplier: "Vitatan")
            ], baseDuration: 45),
            ProcedureZone(name: "Волосиста частина голови", preparations: [
                ZonePreparation(name: "IUSE HAIR (пілінг + мезо)", volume: "8мл", purchasePrice: 2000, sellingPrice: 4000, supplier: "IUSE"),
                ZonePreparation(name: "DR. CYJ Hair Filler", volume: "1мл", purchasePrice: 2000, sellingPrice: 4000, supplier: "DR. CYJ"),
                ZonePreparation(name: "Plinest Hair", volume: "2мл", purchasePrice: 2500, sellingPrice: 5000, supplier: "Plinest")
            ], baseDuration: 90)
        ]
        
        return ProcedureCategory(name: "Біоревіталізація", description: "Зволоження та омолодження шкіри", zones: zones)
    }
    
    private func createPeelsCategory() -> ProcedureCategory {
        let zones = [
            ProcedureZone(name: "Поверхневі пілінги", preparations: [
                ZonePreparation(name: "Азелаїновий", volume: "", purchasePrice: 450, sellingPrice: 900, supplier: ""),
                ZonePreparation(name: "Мигдалевий", volume: "", purchasePrice: 450, sellingPrice: 900, supplier: ""),
                ZonePreparation(name: "Феруловий", volume: "", purchasePrice: 450, sellingPrice: 900, supplier: "")
            ], baseDuration: 45),
            ProcedureZone(name: "Поверхнево-середні пілінги", preparations: [
                ZonePreparation(name: "Комплексний (фотостаріння/пігментація)", volume: "", purchasePrice: 650, sellingPrice: 1300, supplier: "")
            ], baseDuration: 60),
            ProcedureZone(name: "Ревіталізуючі пілінги", preparations: [
                ZonePreparation(name: "Kemikum", volume: "", purchasePrice: 600, sellingPrice: 1200, supplier: ""),
                ZonePreparation(name: "PRX-T 33/ APPex", volume: "", purchasePrice: 750, sellingPrice: 1500, supplier: ""),
                ZonePreparation(name: "JALUPRO Glow Peel", volume: "", purchasePrice: 750, sellingPrice: 1500, supplier: "")
            ], baseDuration: 45)
        ]
        
        return ProcedureCategory(name: "Пілінги", description: "Хімічні пілінги для оновлення шкіри", zones: zones)
    }
    
    private func createRFLiftingCategory() -> ProcedureCategory {
        let zones = [
            ProcedureZone(name: "Обличчя", preparations: [
                ZonePreparation(name: "RF-ліфтинг", volume: "", purchasePrice: 2750, sellingPrice: 5500, supplier: "")
            ], baseDuration: 60),
            ProcedureZone(name: "Обличчя + шия", preparations: [
                ZonePreparation(name: "RF-ліфтинг", volume: "", purchasePrice: 3250, sellingPrice: 6500, supplier: "")
            ], baseDuration: 75),
            ProcedureZone(name: "Обличчя + шия + декольте", preparations: [
                ZonePreparation(name: "RF-ліфтинг", volume: "", purchasePrice: 4000, sellingPrice: 8000, supplier: "")
            ], baseDuration: 90),
            ProcedureZone(name: "Фракційна мезотерапія (DERMAPEN)", preparations: [
                ZonePreparation(name: "Фракційна мезотерапія", volume: "", purchasePrice: 800, sellingPrice: 1600, supplier: "")
            ], baseDuration: 60)
        ]
        
        return ProcedureCategory(name: "RF-ліфтинг", description: "Радіочастотний ліфтинг для підтяжки шкіри", zones: zones)
    }
    
    private func createLipolyticsCategory() -> ProcedureCategory {
        let zones = [
            ProcedureZone(name: "Ліполітики", preparations: [
                ZonePreparation(name: "PB Serum ТРІАДА", volume: "15мл", purchasePrice: 1750, sellingPrice: 3500, supplier: "PB Serum"),
                ZonePreparation(name: "Light Fit", volume: "2мл", purchasePrice: 750, sellingPrice: 1500, supplier: "Light Fit"),
                ZonePreparation(name: "Lipo X", volume: "10мл", purchasePrice: 2000, sellingPrice: 4000, supplier: "Lipo X")
            ], baseDuration: 45)
        ]
        
        return ProcedureCategory(name: "Ліполітики", description: "Ін'єкційний ліполіз для корекції локальних жирових відкладень", zones: zones)
    }
    
    private func createCareCategory() -> ProcedureCategory {
        let zones = [
            ProcedureZone(name: "Чистка обличчя", preparations: [
                ZonePreparation(name: "Чистка обличчя", volume: "", purchasePrice: 650, sellingPrice: 1300, supplier: "")
            ], baseDuration: 90),
            ProcedureZone(name: "Чистка обличчя з пілінгом", preparations: [
                ZonePreparation(name: "Чистка з пілінгом", volume: "", purchasePrice: 750, sellingPrice: 1500, supplier: ""),
                ZonePreparation(name: "Чистка з ревіталізуючим пілінгом", volume: "", purchasePrice: 850, sellingPrice: 1700, supplier: "")
            ], baseDuration: 105),
            ProcedureZone(name: "Чистка обличчя ZO Skin Health", preparations: [
                ZonePreparation(name: "ZO Skin Health зі стимулюючим пілінгом", volume: "", purchasePrice: 1000, sellingPrice: 2000, supplier: "ZO Skin Health")
            ], baseDuration: 120),
            ProcedureZone(name: "Спеціальні догляди", preparations: [
                ZonePreparation(name: "Догляд \"Вогонь & Лід\" IS CLINICAL", volume: "", purchasePrice: 1000, sellingPrice: 2000, supplier: "IS CLINICAL"),
                ZonePreparation(name: "ZO Skin Health \"Ультразволоження\"", volume: "", purchasePrice: 1000, sellingPrice: 2000, supplier: "ZO Skin Health"),
                ZonePreparation(name: "ZO Skin Health \"Терапія акне +контроль жирності\"", volume: "", purchasePrice: 1000, sellingPrice: 2000, supplier: "ZO Skin Health")
            ], baseDuration: 90),
            ProcedureZone(name: "Монодозні догляди CASMARA", preparations: [
                ZonePreparation(name: "Монодозний догляд CASMARA", volume: "", purchasePrice: 1000, sellingPrice: 2000, supplier: "CASMARA")
            ], baseDuration: 60)
        ]
        
        return ProcedureCategory(name: "Доглядові процедури", description: "Професійні догляди для шкіри обличчя", zones: zones)
    }
    
    private func createConsultationCategory() -> ProcedureCategory {
        let zones = [
            ProcedureZone(name: "Консультація", preparations: [
                ZonePreparation(name: "Косметологічна консультація", volume: "", purchasePrice: 0, sellingPrice: 500, supplier: ""),
                ZonePreparation(name: "Консультація з приводу лікування акне первинна", volume: "", purchasePrice: 0, sellingPrice: 800, supplier: ""),
                ZonePreparation(name: "Консультація з приводу лікування акне повторна", volume: "", purchasePrice: 0, sellingPrice: 400, supplier: "")
            ], baseDuration: 30)
        ]
        
        return ProcedureCategory(name: "Консультації", description: "Консультативні послуги косметолога", zones: zones)
    }
    
    // MARK: - Force Setup (Debugging)
    func forceSetupProceduresFromPriceList() {
        print("🚀 ПРИНУДИТЕЛЬНИЙ імпорт процедур з прайсу...")
        
        // Очищаем старые данные
        procedureCategories = []
        
        // Создаем новые категории процедур
        setupProceduresFromPriceList()
        
        print("✅ Примусовий імпорт завершено!")
        print("📊 Створено категорій: \(procedureCategories.count)")
        for category in procedureCategories {
            print("   - \(category.name): \(category.zones.count) зон")
        }
    }
    
    func getProcedureCategoriesInfo() -> String {
        if procedureCategories.isEmpty {
            return "❌ Категорії процедур відсутні"
        }
        
        var info = "📋 КАТЕГОРІЇ ПРОЦЕДУР (\(procedureCategories.count) шт.):\n\n"
        for (index, category) in procedureCategories.enumerated() {
            info += "\(index + 1). \(category.name)\n"
            info += "   📝 Опис: \(category.description)\n"
            info += "   🏷️ Зон: \(category.zones.count) шт.\n"
            for zone in category.zones {
                info += "      • \(zone.name) (\(zone.preparations.count) препаратів)\n"
            }
            info += "\n"
        }
        return info
    }
    
    // MARK: - Склад препаратов
    
    // Добавить новый препарат на склад
    func addStockItem(_ item: StockItem) {
        stockItems.append(item)
        saveData()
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
    func addStockIncoming(stockItemId: UUID, quantity: Int, reason: String) {
        guard let index = stockItems.firstIndex(where: { $0.id == stockItemId }) else { return }
        
        // Увеличиваем остаток
        stockItems[index].currentStock += quantity
        
        // Создаем транзакцию
        let transaction = StockTransaction(
            stockItemId: stockItemId,
            type: .incoming,
            quantity: quantity,
            reason: reason
        )
        stockTransactions.append(transaction)
        
        saveData()
    }
    
    // Списание препарата (при процедуре)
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
    
    // Автоматическое списание препарата при процедуре
    func autoConsumeForProcedure(preparation: ZonePreparation, unitsUsed: Int, clientId: UUID, visitId: UUID) {
        // Ищем препарат на складе, связанный с этим препаратом из настроек
        guard let stockItem = getStockItemByPreparation(by: preparation.id) else {
            print("Препарат \(preparation.name) не найден на складе")
            return
        }
        
        // Списываем препарат
        let reason = "Процедура: \(preparation.name)"
        consumeStock(
            stockItemId: stockItem.id,
            quantity: unitsUsed,
            reason: reason,
            clientId: clientId,
            visitId: visitId
        )
    }
    
    // Синхронизация препаратов со складом при изменении настроек
    func syncStockWithSettings() {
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
                    name: preparation.name,
                    linkedPreparationId: preparation.id,
                    unitType: preparation.name.lowercased().contains("ботулин") ? .units : .pieces,
                    unitsInPackage: preparation.name.lowercased().contains("ботулин") ? 500 : 1,
                    minStock: 50
                )
                stockItems.append(stockItem)
            }
        }
        
        saveData()
    }
} 