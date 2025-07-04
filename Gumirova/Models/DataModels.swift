//
//  DataModels.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 01.07.2025.
//

import SwiftUI

// MARK: - Procedure Constructor Models (NEW)
struct ProcedureCategory: Identifiable, Codable {
    let id: UUID
    var name: String               // "Ботулінотерапія"
    var description: String        // Описание категории
    var zones: [ProcedureZone]     // Доступные зоны
    var isActive: Bool = true
    var usesUnits: Bool = false    // Показывать ли поле "Кількість одиниць"
    
    init(id: UUID = UUID(), name: String, description: String, zones: [ProcedureZone] = [], isActive: Bool = true, usesUnits: Bool = false) {
        self.id = id
        self.name = name
        self.description = description
        self.zones = zones
        self.isActive = isActive
        self.usesUnits = usesUnits
    }
}

struct ProcedureZone: Identifiable, Codable {
    let id: UUID
    var name: String               // "Міжбрів'я"
    var preparations: [ZonePreparation] // Препараты для этой зоны
    var baseDuration: Int = 30     // Базовая длительность в минутах
    
    init(id: UUID = UUID(), name: String, preparations: [ZonePreparation] = [], baseDuration: Int = 30) {
        self.id = id
        self.name = name
        self.preparations = preparations
        self.baseDuration = baseDuration
    }
}

struct ZonePreparation: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String               // "DYSPORT"
    var volume: String             // "1мл" (опционально)
    var purchasePrice: Double      // 🆕 Цена закупки - 1200 грн
    var sellingPrice: Double       // Цена продажи - 2500 грн
    var supplier: String           // Поставщик (опционально)
    var notes: String              // Заметки (опционально)
    
    // Вычисляемые свойства для аналитики
    var profit: Double {
        return sellingPrice - purchasePrice
    }
    
    var profitMargin: Double {
        guard sellingPrice > 0 else { return 0 }
        return (profit / sellingPrice) * 100
    }
    
    init(id: UUID = UUID(), name: String, volume: String = "", purchasePrice: Double, sellingPrice: Double, supplier: String = "", notes: String = "") {
        self.id = id
        self.name = name
        self.volume = volume
        self.purchasePrice = purchasePrice
        self.sellingPrice = sellingPrice
        self.supplier = supplier
        self.notes = notes
    }
}

struct ConstructedProcedure: Identifiable, Codable {
    let id: UUID
    var categoryId: UUID           // ID категории
    var categoryName: String       // "Ботулінотерапія"
    var selectedZones: [SelectedZone] // Выбранные зоны с препаратами
    var totalSellingPrice: Double  // Общая цена продажи
    var totalPurchasePrice: Double // 🆕 Общая цена закупки
    var totalDuration: Int         // Общее время
    
    // Вычисляемые свойства для аналитики
    var totalProfit: Double {
        return totalSellingPrice - totalPurchasePrice
    }
    
    var totalProfitMargin: Double {
        guard totalSellingPrice > 0 else { return 0 }
        return (totalProfit / totalSellingPrice) * 100
    }
    
    init(id: UUID = UUID(), categoryId: UUID, categoryName: String, selectedZones: [SelectedZone] = []) {
        self.id = id
        self.categoryId = categoryId
        self.categoryName = categoryName
        self.selectedZones = selectedZones
        
        // Автоматический расчет итогов
        self.totalSellingPrice = selectedZones.reduce(0) { $0 + $1.preparation.sellingPrice }
        self.totalPurchasePrice = selectedZones.reduce(0) { $0 + $1.preparation.purchasePrice }
        self.totalDuration = selectedZones.reduce(0) { $0 + $1.zone.baseDuration }
    }
}

struct SelectedZone: Identifiable, Codable {
    let id: UUID
    var zone: ProcedureZone        // Выбранная зона
    var preparation: ZonePreparation // Выбранный препарат для этой зоны
    
    init(id: UUID = UUID(), zone: ProcedureZone, preparation: ZonePreparation) {
        self.id = id
        self.zone = zone
        self.preparation = preparation
    }
}

// MARK: - Analytics Models
struct ProcedureAnalytics {
    let categoryName: String
    let totalRevenue: Double       // Общая выручка
    let totalCosts: Double         // Общие затраты
    let totalProfit: Double        // Общая прибыль
    let profitMargin: Double       // Маржинальность %
    let procedureCount: Int        // Количество процедур
    let averageCheck: Double       // Средний чек
}

struct PreparationAnalytics {
    let preparationName: String
    let usageCount: Int            // Количество использований
    let totalRevenue: Double       // Выручка от этого препарата
    let totalCosts: Double         // Затраты на этот препарат
    let totalProfit: Double        // Прибыль
    let profitMargin: Double       // Маржинальность %
}

// MARK: - Client Models
struct Client: Identifiable, Codable {
    let id: UUID
    var firstName: String
    var lastName: String
    var phone: String
    var email: String?
    var instagram: String?
    var birthDate: Date?
    var country: String
    var city: String
    var npAddress: String
    var comment: String?
    var photoURL: URL?
    var photoData: Data?
    var visits: [Visit]
    var purchases: [Purchase]
    
    // Кэшированные вычисляемые свойства для производительности
    var lastVisit: Date? {
        visits.max(by: { $0.date < $1.date })?.date
    }
    
    var lastPurchase: Date? {
        purchases.max(by: { $0.date < $1.date })?.date
    }
    
    var fullName: String {
        "\(firstName) \(lastName)"
    }
}

struct Visit: Identifiable, Codable, Equatable {
    let id: UUID
    let date: Date
    let procedure: String
}

struct VisitDetail {
    let procedureName: String
    let subprocedures: [String]
    let preparations: [String] 
    let unitsCount: Int
    
    static func parse(from procedureString: String) -> [VisitDetail] {
        var details: [VisitDetail] = []
        
        // Разделяем процедуры по ';'
        let procedures = procedureString.components(separatedBy: ";").map { $0.trimmingCharacters(in: .whitespaces) }
        
        for procedure in procedures {
            if procedure.isEmpty { continue }
            
            var procedureName = ""
            var subprocedures: [String] = []
            var preparations: [String] = []
            var unitsCount = 1
            
            // Извлекаем количество единиц (если есть ×N в конце)
            var workingString = procedure
            if let unitsRange = workingString.range(of: #" ×\d+"#, options: .regularExpression) {
                let unitsString = String(workingString[unitsRange])
                unitsCount = Int(unitsString.replacingOccurrences(of: " ×", with: "")) ?? 1
                workingString.removeSubrange(unitsRange)
            }
            
            // Извлекаем препараты [Препарати: ...]
            if let prepRange = workingString.range(of: #"\[Препарати: [^\]]+\]"#, options: .regularExpression) {
                let prepString = String(workingString[prepRange])
                let prepContent = prepString.replacingOccurrences(of: "[Препарати: ", with: "").replacingOccurrences(of: "]", with: "")
                preparations = prepContent.components(separatedBy: ", ").map { $0.trimmingCharacters(in: .whitespaces) }
                workingString.removeSubrange(prepRange)
            }
            
            // Извлекаем подпроцедуры (...)
            if let subRange = workingString.range(of: #"\([^)]+\)"#, options: .regularExpression) {
                let subString = String(workingString[subRange])
                let subContent = subString.replacingOccurrences(of: "(", with: "").replacingOccurrences(of: ")", with: "")
                subprocedures = subContent.components(separatedBy: ", ").map { $0.trimmingCharacters(in: .whitespaces) }
                workingString.removeSubrange(subRange)
            }
            
            // Остается название процедуры
            procedureName = workingString.trimmingCharacters(in: .whitespaces)
            
            details.append(VisitDetail(
                procedureName: procedureName,
                subprocedures: subprocedures,
                preparations: preparations,
                unitsCount: unitsCount
            ))
        }
        
        return details
    }
}

struct Purchase: Identifiable, Codable, Equatable {
    let id: UUID
    let date: Date
    let item: String
    let amount: Double
}

// MARK: - Product Models
struct Product: Identifiable, Codable {
    let id: UUID
    var name: String
    var brand: String
    var category: String
    var purpose: ProductPurpose
    var size: String
    var currentStock: Int
    var minStock: Int
    var purchasePrice: Double
    var sellingPrice: Double
    var expiryDate: Date?
    var recommendedDuration: String
    var supplier: String
    var tags: [String]
    var notes: String?
    var imageData: Data?
    var dateAdded: Date
    
    var isLowStock: Bool {
        currentStock <= minStock
    }
    
    var isExpiringSoon: Bool {
        guard let expiryDate = expiryDate else { return false }
        let daysUntilExpiration = Calendar.current.dateComponents([.day], from: Date(), to: expiryDate).day ?? 0
        return daysUntilExpiration <= 30
    }
    
    init(id: UUID = UUID(), name: String, brand: String, category: String, purpose: ProductPurpose, size: String, currentStock: Int, minStock: Int, purchasePrice: Double, sellingPrice: Double, expiryDate: Date?, recommendedDuration: String, supplier: String, tags: [String], notes: String?, imageData: Data?, dateAdded: Date) {
        self.id = id
        self.name = name
        self.brand = brand
        self.category = category
        self.purpose = purpose
        self.size = size
        self.currentStock = currentStock
        self.minStock = minStock
        self.purchasePrice = purchasePrice
        self.sellingPrice = sellingPrice
        self.expiryDate = expiryDate
        self.recommendedDuration = recommendedDuration
        self.supplier = supplier
        self.tags = tags
        self.notes = notes
        self.imageData = imageData
        self.dateAdded = dateAdded
    }
}

enum ProductPurpose: String, CaseIterable, Codable {
    case sale = "Для продажу"
    case procedure = "Для процедур"
    case universal = "Універсальний"
}

// MARK: - Appointment Models
struct AppointmentProcedure: Identifiable, Codable {
    let id: UUID
    var procedure: Procedure?
    var subprocedures: [Subprocedure]
    var selectedPreparation: PreparationWithPrice? // один препарат для всей процедуры (режим общих препаратов)
    var individualPreparations: [UUID: PreparationWithPrice?] // препараты для каждой подпроцедуры отдельно (ключ - ID подпроцедуры)
    var unitsCount: Int
    
    init(procedure: Procedure? = nil) {
        self.id = UUID()
        self.procedure = procedure
        self.subprocedures = []
        self.selectedPreparation = nil
        self.individualPreparations = [:]
        self.unitsCount = 1
    }
}

// MARK: - New Step-by-Step Procedure Selection
struct SelectedZoneWithPrep: Identifiable, Codable {
    let id: UUID
    var zone: ProcedureZone
    var selectedPreparation: ZonePreparation?
    var unitsCount: Int
    
    var zoneName: String { zone.name }
    var preparationName: String { selectedPreparation?.name ?? "Оберіть препарат" }
    var price: Double { selectedPreparation?.sellingPrice ?? 0 }
    var duration: Int { zone.baseDuration }
    var isComplete: Bool { selectedPreparation != nil }
    
    init(zone: ProcedureZone) {
        self.id = UUID()
        self.zone = zone
        self.selectedPreparation = nil
        self.unitsCount = 1
    }
}

struct NewAppointmentProcedure: Identifiable, Codable {
    let id: UUID
    var selectedCategory: ProcedureCategory?
    var selectedZones: [SelectedZoneWithPrep] // Мультивыбор зон
    
    // Computed properties for display
    var categoryName: String {
        selectedCategory?.name ?? "Оберіть категорію"
    }
    var zoneNames: String {
        selectedZones.map { $0.zoneName }.joined(separator: ", ")
    }
    var preparationNames: String {
        selectedZones.compactMap { $0.selectedPreparation?.name }.joined(separator: ", ")
    }
    var totalPrice: Double {
        return selectedZones.reduce(0) { sum, zoneWithPrep in
            sum + zoneWithPrep.price
        }
    }
    var totalDuration: Int {
        return selectedZones.reduce(0) { sum, zoneWithPrep in
            sum + zoneWithPrep.duration
        }
    }
    var isComplete: Bool {
        selectedCategory != nil && !selectedZones.isEmpty && selectedZones.allSatisfy { $0.isComplete }
    }
    
    init() {
        self.id = UUID()
        self.selectedCategory = nil
        self.selectedZones = []
    }
}

struct Appointment: Identifiable, Codable {
    let id: UUID
    let clientName: String
    let date: Date
    let startTime: Date
    let endTime: Date
    let amount: Double
    let prepayment: Double
    let address: String
    let comment: String
    let sendNotification: Bool
    var procedures: [NewAppointmentProcedure]
    
    init(id: UUID = UUID(), clientName: String, date: Date, startTime: Date, endTime: Date, amount: Double, prepayment: Double = 0, address: String, comment: String, sendNotification: Bool, procedures: [NewAppointmentProcedure]) {
        self.id = id
        self.clientName = clientName
        self.date = date
        self.startTime = startTime
        self.endTime = endTime
        self.amount = amount
        self.prepayment = prepayment
        self.address = address
        self.comment = comment
        self.sendNotification = sendNotification
        self.procedures = procedures
    }
}

struct SelectedProcedure: Identifiable, Codable {
    let id: UUID
    var procedure: String
    var subprocedures: [String]
    var preparations: [String]
    var unitsCount: Int
    var price: Double
    
    init(procedure: String, subprocedures: [String] = [], preparations: [String] = [], unitsCount: Int = 1, price: Double = 0) {
        self.id = UUID()
        self.procedure = procedure
        self.subprocedures = subprocedures
        self.preparations = preparations
        self.unitsCount = unitsCount
        self.price = price
    }
}

// MARK: - Settings Models
struct Procedure: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    var name: String
    var description: String
    var duration: Int // в минутах
    var costPrice: Double // себестоимость
    var sellingPrice: Double // продажная цена
    var zone: String // зона/адрес кабинета
    var isActive: Bool = true
    var hasSubprocedures: Bool
    var subprocedures: [Subprocedure]
    var preparations: [Preparation]
    var useSharedPreparations: Bool = true // если true, препараты применяются ко всем подпроцедурам
    
    init(id: UUID = UUID(), name: String, description: String, duration: Int, costPrice: Double, sellingPrice: Double, zone: String, isActive: Bool = true, hasSubprocedures: Bool = false, subprocedures: [Subprocedure] = [], preparations: [Preparation] = [], useSharedPreparations: Bool = true) {
        self.id = id
        self.name = name
        self.description = description
        self.duration = duration
        self.costPrice = costPrice
        self.sellingPrice = sellingPrice
        self.zone = zone
        self.isActive = isActive
        self.hasSubprocedures = hasSubprocedures
        self.subprocedures = subprocedures
        self.preparations = preparations
        self.useSharedPreparations = useSharedPreparations
    }
}

struct Zone: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var address: String
    var isActive: Bool = true
    
    init(id: UUID = UUID(), name: String, address: String, isActive: Bool = true) {
        self.id = id
        self.name = name
        self.address = address
        self.isActive = isActive
    }
}

struct ProcedureGroup: Identifiable, Codable {
    let id: UUID
    var name: String
    var subprocedures: [Subprocedure]
    var basePrice: Double
}

struct Subprocedure: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    var name: String
    var preparations: [PreparationWithPrice]
    var costPrice: Double
    var units: Int
    var showUnitsCount: Bool
    
    init(id: UUID = UUID(), name: String, preparations: [PreparationWithPrice] = [], costPrice: Double, units: Int, showUnitsCount: Bool = true) {
        self.id = id
        self.name = name
        self.preparations = preparations
        self.costPrice = costPrice
        self.units = units
        self.showUnitsCount = showUnitsCount
    }
}

struct Preparation: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    var name: String
    var amount: Double
    var unit: String
    
    init(id: UUID = UUID(), name: String, amount: Double, unit: String) {
        self.id = id
        self.name = name
        self.amount = amount
        self.unit = unit
    }
}

struct PreparationWithPrice: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    var name: String
    var price: Double
    
    init(id: UUID = UUID(), name: String, price: Double) {
        self.id = id
        self.name = name
        self.price = price
    }
}

// MARK: - Cart Models
struct CartItem: Identifiable, Equatable {
    let id = UUID()
    let product: Product
    var quantity: Int
    var price: Double {
        product.sellingPrice
    }
    var totalPrice: Double {
        Double(quantity) * price
    }
    
    static func == (lhs: CartItem, rhs: CartItem) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Склад препаратов

// Тип единиц измерения для препаратов
enum StockUnitType: String, CaseIterable, Codable {
    case units = "одиниць"      // для ботулотоксина
    case pieces = "шт"          // для филлеров
    case bottles = "флаконів"   // для растворов
    case syringes = "шприців"   // для шприцев
    
    var displayName: String {
        return self.rawValue
    }
}

// Препарат на складе
struct StockItem: Identifiable, Codable {
    let id: UUID
    var name: String                    // "Ботулотоксин А"
    var linkedPreparationId: UUID?      // связь с препаратом из настроек
    var unitType: StockUnitType         // тип единиц измерения
    var unitsInPackage: Int            // единиц в упаковке (500)
    var currentStock: Int              // текущий остаток (480)
    var minStock: Int                  // минимальный остаток (50)
    var purchasePrice: Double          // закупочная цена за упаковку
    var supplier: String               // поставщик
    var expiryDate: Date?              // срок годности
    var createdAt: Date                // дата создания
    var isActive: Bool                 // активен ли препарат
    
    init(id: UUID = UUID(), name: String, linkedPreparationId: UUID? = nil, unitType: StockUnitType, 
         unitsInPackage: Int, currentStock: Int = 0, minStock: Int = 0, purchasePrice: Double = 0, 
         supplier: String = "", expiryDate: Date? = nil, isActive: Bool = true) {
        self.id = id
        self.name = name
        self.linkedPreparationId = linkedPreparationId
        self.unitType = unitType
        self.unitsInPackage = unitsInPackage
        self.currentStock = currentStock
        self.minStock = minStock
        self.purchasePrice = purchasePrice
        self.supplier = supplier
        self.expiryDate = expiryDate
        self.createdAt = Date()
        self.isActive = isActive
    }
    
    // Вычисляемые свойства
    var isLowStock: Bool {
        return currentStock <= minStock
    }
    
    var isExpired: Bool {
        guard let expiryDate = expiryDate else { return false }
        return expiryDate < Date()
    }
    
    var costPerUnit: Double {
        guard unitsInPackage > 0 else { return 0 }
        return purchasePrice / Double(unitsInPackage)
    }
    
    var stockStatusColor: String {
        if isExpired { return "red" }
        if isLowStock { return "orange" }
        return "green"
    }
    
    var stockStatusText: String {
        if isExpired { return "Прострочений" }
        if isLowStock { return "Мало залишків" }
        return "В наявності"
    }
}

// Операции со складом
enum StockTransactionType: String, CaseIterable, Codable {
    case incoming = "Поступление"       // поступление товара
    case consumption = "Списание"       // списание при процедуре
    case adjustment = "Корректировка"   // ручная корректировка
    case expired = "Просрочка"          // списание просроченного
    
    var displayName: String {
        return self.rawValue
    }
}

// Операция со складом
struct StockTransaction: Identifiable, Codable {
    let id: UUID
    let stockItemId: UUID              // ID препарата
    let type: StockTransactionType     // тип операции
    let quantity: Int                  // количество (+ или -)
    let reason: String                 // причина операции
    let clientId: UUID?               // ID клиента (если списание на процедуру)
    let visitId: UUID?                // ID визита (если списание на процедуру)
    let createdAt: Date               // дата операции
    let createdBy: String             // кто создал операцию
    
    init(id: UUID = UUID(), stockItemId: UUID, type: StockTransactionType, quantity: Int, 
         reason: String, clientId: UUID? = nil, visitId: UUID? = nil, createdBy: String = "Admin") {
        self.id = id
        self.stockItemId = stockItemId
        self.type = type
        self.quantity = quantity
        self.reason = reason
        self.clientId = clientId
        self.visitId = visitId
        self.createdAt = Date()
        self.createdBy = createdBy
    }
    
    var isPositive: Bool {
        return quantity > 0
    }
    
    var displayQuantity: String {
        return isPositive ? "+\(quantity)" : "\(quantity)"
    }
} 