//
//  DataModels.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 01.07.2025.
//

import SwiftUI

// MARK: - Zone (Кабинет/Зона работы)
struct Zone: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var address: String
    
    init(id: UUID = UUID(), name: String, address: String) {
        self.id = id
        self.name = name
        self.address = address
    }
}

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
    var usesFixedPrice: Bool = false // Показывать фиксированную цену без выбора препарата
    var fixedPrice: Double = 0      // Фиксированная цена зоны, если usesFixedPrice = true
    
    init(
        id: UUID = UUID(),
        name: String,
        preparations: [ZonePreparation] = [],
        baseDuration: Int = 30,
        usesFixedPrice: Bool = false,
        fixedPrice: Double = 0
    ) {
        self.id = id
        self.name = name
        self.preparations = preparations
        self.baseDuration = baseDuration
        self.usesFixedPrice = usesFixedPrice
        self.fixedPrice = fixedPrice
    }
}

// 🆕 Упрощенная структура - только ссылка на StockItem
struct ZonePreparation: Identifiable, Codable, Hashable {
    let id: UUID
    var stockItemId: UUID          // 🆕 ID препарата на складе
    var displayName: String        // Отображаемое имя (например, "DYSPORT 500u")
    var volume: String             // "1мл" (опционально)
    var notes: String              // Заметки (опционально)
    var procedurePrice: Double     // 🆕 ИСПРАВЛЕНО: Цена услуги для этого препарата
    
    init(id: UUID = UUID(), stockItemId: UUID, displayName: String, volume: String = "", notes: String = "", procedurePrice: Double = 0) {
        self.id = id
        self.stockItemId = stockItemId
        self.displayName = displayName
        self.volume = volume
        self.notes = notes
        self.procedurePrice = procedurePrice
    }
}

// 🆕 Обновленная структура с количеством единиц
struct SelectedZone: Identifiable, Codable {
    let id: UUID
    var zone: ProcedureZone        // Выбранная зона
    var preparation: ZonePreparation // Выбранный препарат для этой зоны
    var unitsCount: Int            // 🆕 Количество единиц (для ботулотоксина)
    
    init(id: UUID = UUID(), zone: ProcedureZone, preparation: ZonePreparation, unitsCount: Int = 1) {
        self.id = id
        self.zone = zone
        self.preparation = preparation
        self.unitsCount = unitsCount
    }
}

// 🆕 Обновленная структура для работы с новой архитектурой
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
    
    // 🆕 Функция для расчета с учетом StockItem
    func calculatePrices(stockItems: [StockItem]) -> (sellingPrice: Double, purchasePrice: Double) {
        var totalSelling = 0.0
        var totalPurchase = 0.0
        
        for selectedZone in selectedZones {
            if let stockItem = stockItems.first(where: { $0.id == selectedZone.preparation.stockItemId }) {
                // 🔧 ИСПРАВЛЕНО: Все препараты работают с фиксированной ценой услуги
                let sellingPrice = selectedZone.preparation.procedurePrice
                
                totalSelling += sellingPrice
                totalPurchase += stockItem.costPerUnit * Double(selectedZone.unitsCount)
            }
        }
        
        return (totalSelling, totalPurchase)
    }
    
    init(id: UUID = UUID(), categoryId: UUID, categoryName: String, selectedZones: [SelectedZone] = []) {
        self.id = id
        self.categoryId = categoryId
        self.categoryName = categoryName
        self.selectedZones = selectedZones
        
        // Базовые значения - реальные цены рассчитываются в calculatePrices
        self.totalSellingPrice = 0
        self.totalPurchasePrice = 0
        self.totalDuration = selectedZones.reduce(0) { $0 + $1.zone.baseDuration }
    }
}

// MARK: - Analytics Models
struct ProcedureAnalytics {
    let categoryName: String
    let totalRevenue: Double       // Общая выручка
    let totalCosts: Double         // Общие затраты
    let totalProfit: Double        // Общая прибыль
    let profitMargin: Double       // Маржинальность %
    let procedureCount: Int        // Количество услуг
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
    var createdAt: Date
    
    init(
        id: UUID = UUID(),
        firstName: String,
        lastName: String,
        phone: String,
        email: String? = nil,
        instagram: String? = nil,
        birthDate: Date? = nil,
        country: String = "",
        city: String = "",
        npAddress: String = "",
        comment: String? = nil,
        photoURL: URL? = nil,
        photoData: Data? = nil,
        visits: [Visit] = [],
        purchases: [Purchase] = [],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.phone = phone
        self.email = email
        self.instagram = instagram
        self.birthDate = birthDate
        self.country = country
        self.city = city
        self.npAddress = npAddress
        self.comment = comment
        self.photoURL = photoURL
        self.photoData = photoData
        self.visits = visits
        self.purchases = purchases
        self.createdAt = createdAt
    }
    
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
        
        // Разделяем услуги по ';'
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
            
            // Извлекаем подуслуги (...)
            if let subRange = workingString.range(of: #"\([^)]+\)"#, options: .regularExpression) {
                let subString = String(workingString[subRange])
                let subContent = subString.replacingOccurrences(of: "(", with: "").replacingOccurrences(of: ")", with: "")
                subprocedures = subContent.components(separatedBy: ", ").map { $0.trimmingCharacters(in: .whitespaces) }
                workingString.removeSubrange(subRange)
            }
            
            // Что осталось - это название услуги
            procedureName = workingString.trimmingCharacters(in: .whitespaces)
            
            let detail = VisitDetail(
                procedureName: procedureName,
                subprocedures: subprocedures,
                preparations: preparations,
                unitsCount: unitsCount
            )
            details.append(detail)
        }
        
        return details
    }
}

struct Purchase: Identifiable, Codable, Equatable {
    let id: UUID
    let date: Date
    let products: [Product]
    let totalPrice: Double
    let paymentMethod: String
    let notes: String?
    
    static func == (lhs: Purchase, rhs: Purchase) -> Bool {
        lhs.id == rhs.id
    }
}

struct Product: Identifiable, Codable {
    let id: UUID
    var name: String
    var brandName: String
    var category: String
    var sellingPrice: Double
    var purchasePrice: Double
    var currentStock: Int
    var minStock: Int
    var maxStock: Int
    var supplier: String
    var notes: String?
    var isActive: Bool = true
    var createdAt: Date
    var updatedAt: Date
    
    init(id: UUID = UUID(), name: String, brandName: String, category: String, sellingPrice: Double, purchasePrice: Double, currentStock: Int, minStock: Int, maxStock: Int, supplier: String, notes: String? = nil, isActive: Bool = true) {
        self.id = id
        self.name = name
        self.brandName = brandName
        self.category = category
        self.sellingPrice = sellingPrice
        self.purchasePrice = purchasePrice
        self.currentStock = currentStock
        self.minStock = minStock
        self.maxStock = maxStock
        self.supplier = supplier
        self.notes = notes
        self.isActive = isActive
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    // Вычисляемые свойства
    var isLowStock: Bool {
        return currentStock <= minStock
    }
    
    var isOutOfStock: Bool {
        return currentStock <= 0
    }
    
    var profit: Double {
        return sellingPrice - purchasePrice
    }
    
    var profitMargin: Double {
        guard sellingPrice > 0 else { return 0 }
        return (profit / sellingPrice) * 100
    }
    
    var stockStatusColor: String {
        if isOutOfStock { return "red" }
        if isLowStock { return "orange" }
        return "green"
    }
    
    var stockStatusText: String {
        if isOutOfStock { return "Відсутній" }
        if isLowStock { return "Мало" }
        return "В наявності"
    }
}

// MARK: - Address Models
struct Address: Identifiable, Codable {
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

// MARK: - Legacy Models (для совместимости)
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

// Типы единиц измерения для складских товаров
enum StockUnitType: String, CaseIterable, Codable {
    case units = "units"           // единицы (Dysport, Botox)
    case pieces = "pieces"         // штуки
    case bottles = "bottles"       // флаконы
    case syringes = "syringes"     // шприцы (филеры)
    
    var displayName: String {
        switch self {
        case .units: return "одиниць"
        case .pieces: return "шт"
        case .bottles: return "флаконів"
        case .syringes: return "шприців"
        }
    }
}

// 🔥 УДАЛЕНО: PricingType enum - больше не используется

// 🆕 Обновленная структура StockItem - упрощенная для фиксированной цены услуги
struct StockItem: Identifiable, Codable {
    let id: UUID
    var name: String                    // "DYSPORT 500u"
    var linkedPreparationId: UUID?      // связь с препаратом из настроек
    var unitType: StockUnitType         // тип единиц измерения
    var unitsInPackage: Int            // единиц в упаковке (500)
    var currentStock: Int              // текущий остаток (480)
    var minStock: Int                  // минимальный остаток (50)
    var purchasePrice: Double          // закупочная цена за упаковку (8000 грн)
    // 🔥 УДАЛЕНО: pricingType и unitSellingPrice - больше не используются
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
        // 🔥 УДАЛЕНО: pricingType и unitSellingPrice из инициализатора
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
    
    // 🔥 УДАЛЕНО: profitPerUnit и profitMargin - больше не используются
    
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
    case consumption = "Списание"       // списание при услуге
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
    let clientId: UUID?               // ID клиента (если списание на услугу)
    let visitId: UUID?                // ID визита (если списание на услугу)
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

// MARK: - Appointment Models (для совместимости)
struct Appointment: Identifiable, Codable {
    let id: UUID
    var clientName: String
    var date: Date
    var startTime: Date
    var endTime: Date
    var amount: Double
    var prepayment: Double
    var address: String
    var comment: String
    var sendNotification: Bool
    var procedures: [NewAppointmentProcedure]
    
    init(id: UUID = UUID(), clientName: String, date: Date, startTime: Date, endTime: Date, amount: Double, prepayment: Double = 0, address: String = "", comment: String = "", sendNotification: Bool = true, procedures: [NewAppointmentProcedure] = []) {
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
    
    // Статусы и типы платежей
    enum Status: String, Codable, CaseIterable {
        case scheduled = "scheduled"
        case confirmed = "confirmed"
        case inProgress = "in_progress"
        case completed = "completed"
        case cancelled = "cancelled"
        case noShow = "no_show"
        
        var displayName: String {
            switch self {
            case .scheduled: return "Запланована"
            case .confirmed: return "Підтверджена"
            case .inProgress: return "В процесі"
            case .completed: return "Завершена"
            case .cancelled: return "Скасована"
            case .noShow: return "Не з'явився"
            }
        }
    }
    
    enum PaymentStatus: String, Codable, CaseIterable {
        case pending = "pending"
        case partial = "partial"
        case paid = "paid"
        case refunded = "refunded"
        
        var displayName: String {
            switch self {
            case .pending: return "Очікує оплати"
            case .partial: return "Частково оплачено"
            case .paid: return "Оплачено"
            case .refunded: return "Повернуто"
            }
        }
    }
}

// MARK: - NewAppointmentProcedure (для построения услуг)
struct NewAppointmentProcedure: Identifiable, Codable {
    let id: UUID
    var selectedCategory: ProcedureCategory?
    var selectedZones: [SelectedZoneWithPrep]
    
    var categoryName: String {
        selectedCategory?.name ?? ""
    }
    
    var totalPrice: Double {
        return selectedZones.reduce(0.0) { total, zone in
            // 🔧 ИСПРАВЛЕНО: Цена теперь берется из зоны (zone.procedurePrice или customPrice)
            let zonePrice = zone.effectivePrice
            let unitsCount = Double(zone.unitsCount)
            return total + (zonePrice * unitsCount)
        }
    }
    
    var totalDuration: Int {
        selectedZones.reduce(0) { $0 + $1.zone.baseDuration }
    }
    
    var isComplete: Bool {
        selectedCategory != nil && !selectedZones.isEmpty && selectedZones.allSatisfy { $0.isComplete }
    }
    
    init(id: UUID = UUID(), selectedCategory: ProcedureCategory? = nil, selectedZones: [SelectedZoneWithPrep] = []) {
        self.id = id
        self.selectedCategory = selectedCategory
        self.selectedZones = selectedZones
    }
}

// MARK: - SelectedZoneWithPrep (выбранная зона с препаратом)
struct SelectedZoneWithPrep: Identifiable, Codable {
    let id: UUID
    var zone: ProcedureZone
    var selectedPreparation: ZonePreparation?
    var unitsCount: Int
    var customPrice: Double? // 🆕 Пользовательская цена для скидок (если nil, используется preparation.procedurePrice)
    
    var zoneName: String {
        zone.name
    }
    
    var preparationName: String {
        if zone.usesFixedPrice {
            let priceText = NumberFormatterHelper.shared.formatCurrency(zone.fixedPrice)
            return "Фіксована вартість: \(priceText)"
        }
        return selectedPreparation?.displayName ?? "Оберіть препарат"
    }
    
    var isComplete: Bool {
        zone.usesFixedPrice || selectedPreparation != nil
    }
    
    // 🔧 ИСПРАВЛЕНО: Эффективная цена (пользовательская или из препарата)
    var effectivePrice: Double {
        if zone.usesFixedPrice {
            return customPrice ?? zone.fixedPrice
        }
        return customPrice ?? (selectedPreparation?.procedurePrice ?? 0)
    }
    
    init(id: UUID = UUID(), zone: ProcedureZone, selectedPreparation: ZonePreparation? = nil, unitsCount: Int = 1, customPrice: Double? = nil) {
        self.id = id
        self.zone = zone
        // 🔧 ИСПРАВЛЕНО: Автоматически выбираем первый препарат если доступен и требуется
        if zone.usesFixedPrice {
            self.selectedPreparation = nil
        } else {
            self.selectedPreparation = selectedPreparation ?? zone.preparations.first
        }
        self.unitsCount = unitsCount
        self.customPrice = customPrice
    }
} 

// MARK: - Additional Models for Compatibility

// Тип назначения продукта
enum ProductPurpose: String, Codable, CaseIterable {
    case purchase = "purchase"
    case sale = "sale"
    case `internal` = "internal"
    case procedure = "procedure"
    
    var displayName: String {
        switch self {
        case .purchase: return "Закупка"
        case .sale: return "Продажа"
        case .`internal`: return "Внутреннее использование"
        case .procedure: return "Услуги"
        }
    }
}

// Тип услуги (для совместимости)
struct Procedure: Identifiable, Codable {
    let id: UUID
    var name: String
    var description: String
    var duration: Int
    var price: Double
    var isActive: Bool
    
    init(id: UUID = UUID(), name: String, description: String, duration: Int, price: Double, isActive: Bool = true) {
        self.id = id
        self.name = name
        self.description = description
        self.duration = duration
        self.price = price
        self.isActive = isActive
    }
} 

// Остатки препаратов у клиентов (для филеров)
struct ClientDrugBalance: Identifiable, Codable {
    let id: UUID
    let clientId: UUID              // ID клиента
    let stockItemId: UUID           // ID препарата
    var remainingUnits: Double      // остаток в единицах (например, 0.5 шприца)
    var purchasedUnits: Double      // изначально купленное количество
    var purchasePrice: Double       // цена покупки
    let purchaseDate: Date          // дата покупки
    var expiryDate: Date           // срок годности остатка (обычно 2-4 недели)
    var notes: String              // заметки ("докол губ", "коррекция носогубных складок")
    var isActive: Bool             // активен ли остаток
    let createdAt: Date
    
    init(id: UUID = UUID(), clientId: UUID, stockItemId: UUID, remainingUnits: Double, 
         purchasedUnits: Double, purchasePrice: Double, expiryWeeks: Int = 4, notes: String = "") {
        self.id = id
        self.clientId = clientId
        self.stockItemId = stockItemId
        self.remainingUnits = remainingUnits
        self.purchasedUnits = purchasedUnits
        self.purchasePrice = purchasePrice
        self.purchaseDate = Date()
        self.expiryDate = Calendar.current.date(byAdding: .weekOfYear, value: expiryWeeks, to: Date()) ?? Date()
        self.notes = notes
        self.isActive = true
        self.createdAt = Date()
    }
    
    // Вычисляемые свойства
    var isExpired: Bool {
        return expiryDate < Date()
    }
    
    var isEmpty: Bool {
        return remainingUnits <= 0
    }
    
    var shouldDispose: Bool {
        return isExpired || isEmpty
    }
    
    var daysUntilExpiry: Int {
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: Date(), to: expiryDate).day ?? 0
        return max(0, days)
    }
    
    var usedUnits: Double {
        return purchasedUnits - remainingUnits
    }
    
    var usagePercentage: Double {
        guard purchasedUnits > 0 else { return 0 }
        return (usedUnits / purchasedUnits) * 100
    }
}

// Операции с остатками клиентов
enum ClientBalanceTransactionType: String, CaseIterable, Codable {
    case purchase = "Покупка"           // покупка препарата
    case usage = "Використання"         // использование на услуге
    case disposal = "Утилізація"        // утилизация просроченного
    case correction = "Корекція"        // корректировка остатка
    
    var displayName: String {
        return self.rawValue
    }
}

// История операций с остатками клиентов
struct ClientBalanceTransaction: Identifiable, Codable {
    let id: UUID
    let balanceId: UUID                    // ID записи остатка
    let type: ClientBalanceTransactionType // тип операции
    let unitsChanged: Double               // изменение количества (+ или -)
    let reason: String                     // причина операции
    let performedBy: String                // кто выполнил
    let createdAt: Date
    
    init(id: UUID = UUID(), balanceId: UUID, type: ClientBalanceTransactionType, 
         unitsChanged: Double, reason: String, performedBy: String = "Doctor") {
        self.id = id
        self.balanceId = balanceId
        self.type = type
        self.unitsChanged = unitsChanged
        self.reason = reason
        self.performedBy = performedBy
        self.createdAt = Date()
    }
} 

// MARK: - Compatibility Extensions

extension Client {
    // Совместимость с ViewModels
    var name: String {
        get { fullName }
    }
    
    var birthday: Date? {
        get { birthDate }
        set { 
            // Это read-only для совместимости, фактические изменения нужно делать через birthDate
        }
    }
    
    var notes: String {
        get { comment ?? "" }
        set {
            // Это read-only для совместимости, фактические изменения нужно делать через comment
        }
    }
    
    // createdAt теперь хранимое свойство в основной структуре
}

extension Appointment {
    // Совместимость с ViewModels
    var dateTime: Date {
        get { startTime }
        set { 
            // Это read-only для совместимости
        }
    }
    
    var serviceName: String {
        get { procedures.first?.selectedCategory?.name ?? "Услуга" }
        set {
            // Это read-only для совместимости
        }
    }
    
    var clientId: UUID {
        // Возвращаем случайный UUID для совместимости
        return UUID()
    }
    
    var duration: TimeInterval {
        return endTime.timeIntervalSince(startTime)
    }
    
    var price: Double {
        get { amount }
        set {
            // Это read-only для совместимости
        }
    }
    
    var status: AppointmentStatus {
        get { .scheduled } // По умолчанию
        set {
            // Это read-only для совместимости
        }
    }
    
    var notes: String {
        get { comment }
        set {
            // Это read-only для совместимости
        }
    }
    
    var createdAt: Date {
        return date
    }
    
    var updatedAt: Date {
        return date
    }
} 
