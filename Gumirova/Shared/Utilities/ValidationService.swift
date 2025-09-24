//
//  ValidationService.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 01.07.2025.
//

import Foundation

// MARK: - Validation Result
struct ValidationResult {
    let isValid: Bool
    let errors: [String]
    
    init(isValid: Bool, errors: [String] = []) {
        self.isValid = isValid
        self.errors = errors
    }

    var errorMessage: String? {
        errors.first
    }
    
    static func success() -> ValidationResult {
        return ValidationResult(isValid: true)
    }
    
    static func failure(_ errors: [String]) -> ValidationResult {
        return ValidationResult(isValid: false, errors: errors)
    }
    
    static func failure(_ error: String) -> ValidationResult {
        return ValidationResult(isValid: false, errors: [error])
    }

    static var valid: ValidationResult {
        ValidationResult(isValid: true)
    }

    static func invalid(_ error: String) -> ValidationResult {
        ValidationResult(isValid: false, errors: [error])
    }

    static func combineResults(_ results: [ValidationResult]) -> ValidationResult {
        guard !results.isEmpty else { return .valid }
        let allValid = results.allSatisfy { $0.isValid }
        let aggregatedErrors = results.flatMap { $0.errors }
        return ValidationResult(isValid: allValid, errors: aggregatedErrors)
    }
}

// MARK: - Validation Service
class ValidationService {
    static let shared = ValidationService()
    
    private init() {}
    
    // MARK: - Client Validation
    func validateClient(
        firstName: String,
        lastName: String,
        phone: String,
        email: String = "",
        instagram: String = ""
    ) -> [String: ValidationResult] {
        return [
            "firstName": validateName(firstName, fieldName: "Имя"),
            "lastName": validateName(lastName, fieldName: "Фамилия"),
            "phone": validatePhone(phone),
            "email": validateEmail(email),
            "instagram": validateInstagram(instagram)
        ]
    }
    
    func validateAll(_ results: [ValidationResult]) -> ValidationResult {
        let allValid = results.allSatisfy { $0.isValid }
        let allErrors = results.flatMap { $0.errors }
        return ValidationResult(isValid: allValid, errors: allErrors)
    }
    
    // MARK: - Field Validation
    func validateName(_ name: String, fieldName: String) -> ValidationResult {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if trimmed.isEmpty {
            return .failure("\(fieldName) не может быть пустым")
        }
        
        if trimmed.count < 2 {
            return .failure("\(fieldName) должен содержать минимум 2 символа")
        }
        
        if trimmed.count > 50 {
            return .failure("\(fieldName) не может быть длиннее 50 символов")
        }
        
        // Проверяем на допустимые символы (только буквы, пробелы и дефисы)
        let allowedCharacters = CharacterSet.letters.union(.whitespaces).union(CharacterSet(charactersIn: "-"))
        if !trimmed.unicodeScalars.allSatisfy({ allowedCharacters.contains($0) }) {
            return .failure("\(fieldName) может содержать только буквы, пробелы и дефисы")
        }
        
        return .success()
    }
    
    func validatePhone(_ phone: String) -> ValidationResult {
        let trimmed = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if trimmed.isEmpty {
            return .failure("Номер телефона не может быть пустым")
        }
        
        // Удаляем все символы кроме цифр
        let digitsOnly = trimmed.replacingOccurrences(of: "[^0-9]", with: "", options: .regularExpression)
        
        if digitsOnly.count < 10 {
            return .failure("Номер телефона должен содержать минимум 10 цифр")
        }
        
        if digitsOnly.count > 15 {
            return .failure("Номер телефона не может быть длиннее 15 цифр")
        }
        
        // Проверяем украинский формат
        if !trimmed.hasPrefix("+380") && !trimmed.hasPrefix("380") && !trimmed.hasPrefix("0") {
            return .failure("Неверный формат номера телефона")
        }
        
        return .success()
    }
    
    func validateEmail(_ email: String) -> ValidationResult {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Если email пустой, считаем валидным (необязательное поле)
        if trimmed.isEmpty {
            return .success()
        }
        
        // Проверяем базовый формат email
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        
        if !emailPredicate.evaluate(with: trimmed) {
            return .failure("Неверный формат email адреса")
        }
        
        if trimmed.count > 254 {
            return .failure("Email адрес слишком длинный")
        }
        
        return .success()
    }
    
    func validateInstagram(_ instagram: String) -> ValidationResult {
        let trimmed = instagram.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Если Instagram пустой, считаем валидным (необязательное поле)
        if trimmed.isEmpty {
            return .success()
        }
        
        // Проверяем формат Instagram username
        let instagramRegex = "^[a-zA-Z0-9._]{1,30}$"
        let instagramPredicate = NSPredicate(format: "SELF MATCHES %@", instagramRegex)
        
        if !instagramPredicate.evaluate(with: trimmed) {
            return .failure("Неверный формат Instagram username")
        }
        
        return .success()
    }
    
    // MARK: - Appointment Validation
    func validateAppointment(
        clientName: String,
        serviceName: String,
        startTime: Date,
        endTime: Date,
        amount: Double
    ) -> ValidationResult {
        var errors: [String] = []
        
        // Проверяем имя клиента
        let clientNameResult = validateName(clientName, fieldName: "Имя клиента")
        if !clientNameResult.isValid {
            errors.append(contentsOf: clientNameResult.errors)
        }
        
        // Проверяем название услуги
        let serviceNameResult = validateName(serviceName, fieldName: "Название услуги")
        if !serviceNameResult.isValid {
            errors.append(contentsOf: serviceNameResult.errors)
        }
        
        // Проверяем время
        if startTime >= endTime {
            errors.append("Время начала должно быть раньше времени окончания")
        }
        
        if startTime < Date() {
            errors.append("Нельзя создавать записи в прошлом")
        }
        
        // Проверяем сумму
        if amount < 0 {
            errors.append("Сумма не может быть отрицательной")
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors)
    }
    
    // MARK: - Product Validation
    func validateProduct(
        name: String,
        brandName: String,
        category: String,
        sellingPrice: Double,
        purchasePrice: Double,
        currentStock: Int,
        minStock: Int,
        maxStock: Int
    ) -> ValidationResult {
        var errors: [String] = []
        
        // Проверяем название
        let nameResult = validateName(name, fieldName: "Название товара")
        if !nameResult.isValid {
            errors.append(contentsOf: nameResult.errors)
        }
        
        // Проверяем бренд
        let brandResult = validateName(brandName, fieldName: "Бренд")
        if !brandResult.isValid {
            errors.append(contentsOf: brandResult.errors)
        }
        
        // Проверяем категорию
        let categoryResult = validateName(category, fieldName: "Категория")
        if !categoryResult.isValid {
            errors.append(contentsOf: categoryResult.errors)
        }
        
        // Проверяем цены
        if sellingPrice < 0 {
            errors.append("Цена продажи не может быть отрицательной")
        }
        
        if purchasePrice < 0 {
            errors.append("Цена закупки не может быть отрицательной")
        }
        
        if sellingPrice < purchasePrice {
            errors.append("Цена продажи должна быть больше цены закупки")
        }
        
        // Проверяем остатки
        if currentStock < 0 {
            errors.append("Текущий остаток не может быть отрицательным")
        }
        
        if minStock < 0 {
            errors.append("Минимальный остаток не может быть отрицательным")
        }
        
        if maxStock < minStock {
            errors.append("Максимальный остаток должен быть больше минимального")
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors)
    }
    
    // MARK: - Stock Item Validation
    func validateStockItem(
        name: String,
        unitsInPackage: Int,
        currentStock: Int,
        minStock: Int,
        purchasePrice: Double,
        supplier: String
    ) -> ValidationResult {
        var errors: [String] = []
        
        // Проверяем название
        let nameResult = validateName(name, fieldName: "Название препарата")
        if !nameResult.isValid {
            errors.append(contentsOf: nameResult.errors)
        }
        
        // Проверяем количество единиц в упаковке
        if unitsInPackage <= 0 {
            errors.append("Количество единиц в упаковке должно быть больше 0")
        }
        
        // Проверяем остатки
        if currentStock < 0 {
            errors.append("Текущий остаток не может быть отрицательным")
        }
        
        if minStock < 0 {
            errors.append("Минимальный остаток не может быть отрицательным")
        }
        
        // Проверяем цену
        if purchasePrice < 0 {
            errors.append("Цена закупки не может быть отрицательной")
        }
        
        // Проверяем поставщика
        let supplierResult = validateName(supplier, fieldName: "Поставщик")
        if !supplierResult.isValid {
            errors.append(contentsOf: supplierResult.errors)
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors)
    }
    
    // MARK: - Date Validation
    func validateDate(_ date: Date, fieldName: String) -> ValidationResult {
        let calendar = Calendar.current
        let now = Date()
        
        // Проверяем, что дата не в далеком прошлом
        if let yearsAgo = calendar.date(byAdding: .year, value: -100, to: now),
           date < yearsAgo {
            return .failure("\(fieldName) не может быть в далеком прошлом")
        }
        
        // Проверяем, что дата не в далеком будущем
        if let yearsAhead = calendar.date(byAdding: .year, value: 10, to: now),
           date > yearsAhead {
            return .failure("\(fieldName) не может быть в далеком будущем")
        }
        
        return .success()
    }
    
    // MARK: - Amount Validation
    func validateAmount(_ amount: Double, fieldName: String) -> ValidationResult {
        if amount < 0 {
            return .failure("\(fieldName) не может быть отрицательным")
        }
        
        if amount > 1_000_000 {
            return .failure("\(fieldName) слишком большой")
        }
        
        return .success()
    }
    
    // MARK: - Performance Optimizations
    private let emailPredicate = NSPredicate(format: "SELF MATCHES %@", "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}")
    private let instagramPredicate = NSPredicate(format: "SELF MATCHES %@", "^[a-zA-Z0-9._]{1,30}$")
    
    // MARK: - Cached Validation
    private var validationCache: [String: ValidationResult] = [:]
    private let cacheQueue = DispatchQueue(label: "validation.cache", attributes: .concurrent)
    
    func validateWithCache(_ value: String, type: String) -> ValidationResult {
        let cacheKey = "\(type):\(value)"
        
        // Проверяем кэш
        var cachedResult: ValidationResult?
        cacheQueue.sync {
            cachedResult = validationCache[cacheKey]
        }
        
        if let cached = cachedResult {
            return cached
        }
        
        // Выполняем валидацию
        let result: ValidationResult
        switch type {
        case "email":
            result = validateEmail(value)
        case "phone":
            result = validatePhone(value)
        case "instagram":
            result = validateInstagram(value)
        default:
            result = .success()
        }
        
        // Сохраняем в кэш
        cacheQueue.async(flags: .barrier) {
            self.validationCache[cacheKey] = result
        }
        
        return result
    }
    
    func clearValidationCache() {
        cacheQueue.async(flags: .barrier) {
            self.validationCache.removeAll()
        }
    }
}

// MARK: - Validation Extensions
extension String {
    var isValidEmail: Bool {
        ValidationService.shared.validateEmail(self).isValid
    }
    
    var isValidPhone: Bool {
        ValidationService.shared.validatePhone(self).isValid
    }
    
    var isValidInstagram: Bool {
        ValidationService.shared.validateInstagram(self).isValid
    }
}

extension Double {
    var isValidAmount: Bool {
        ValidationService.shared.validateAmount(self, fieldName: "Сумма").isValid
    }
}

extension Date {
    var isValidDate: Bool {
        ValidationService.shared.validateDate(self, fieldName: "Дата").isValid
    }
} 
