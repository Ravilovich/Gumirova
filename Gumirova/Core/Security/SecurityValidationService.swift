//
//  SecurityValidationService.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 01.07.2025.
//

import Foundation
import SwiftUI

// MARK: - Security Validation Service
@MainActor
class SecurityValidationService: ObservableObject {
    static let shared = SecurityValidationService()
    
    private init() {}
    
    // MARK: - Security Constants
    
    private static let maxInputLength = 1000
    private static let maxNameLength = 100
    private static let maxEmailLength = 254
    private static let maxPhoneLength = 20
    private static let maxDescriptionLength = 2000
    private static let maxFileNameLength = 255
    
    // Опасные символы и паттерны
    private static let dangerousPatterns = [
        "<script", "</script>", "javascript:", "vbscript:", "onload=", "onerror=",
        "onclick=", "onmouseover=", "onfocus=", "onblur=", "onchange=", "onsubmit=",
        "eval(", "setTimeout(", "setInterval(", "Function(", "alert(", "confirm(",
        "prompt(", "document.cookie", "localStorage", "sessionStorage", "innerHTML",
        "outerHTML", "insertAdjacentHTML", "document.write", "document.writeln",
        "exec(", "system(", "shell_exec(", "passthru(", "file_get_contents(",
        "fopen(", "fread(", "fwrite(", "unlink(", "rmdir(", "mkdir(", "chmod(",
        "SELECT ", "INSERT ", "UPDATE ", "DELETE ", "DROP ", "CREATE ", "ALTER ",
        "UNION ", "OR ", "AND ", "' OR '", "' AND '", "1=1", "1' OR '1'='1",
        "--", "/*", "*/", "xp_", "sp_", "EXEC ", "EXECUTE ", "CAST(", "CONVERT("
    ]
    
    // MARK: - Основные методы валидации
    
    /// Безопасная валидация пользовательского ввода
    static func validateSecureInput(_ input: String, fieldName: String, maxLength: Int? = nil) -> ValidationResult {
        let sanitized = sanitizeString(input)
        let limit = maxLength ?? maxInputLength
        
        var errors: [String] = []
        
        // Проверка длины
        if sanitized.count > limit {
            errors.append("\(fieldName) превышает максимальную длину (\(limit) символов)")
        }
        
        // Проверка на опасные паттерны
        if containsDangerousPatterns(sanitized) {
            errors.append("\(fieldName) содержит недопустимые символы или код")
        }
        
        // Проверка на SQL инъекции
        if containsSQLInjection(sanitized) {
            errors.append("\(fieldName) содержит потенциально опасный SQL код")
        }
        
        // Проверка на XSS
        if containsXSS(sanitized) {
            errors.append("\(fieldName) содержит потенциально опасный JavaScript код")
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors)
    }
    
    /// Безопасная валидация имени
    static func validateSecureName(_ name: String, fieldName: String) -> ValidationResult {
        let sanitized = sanitizeString(name)
        
        var errors: [String] = []
        
        if sanitized.isEmpty {
            errors.append("\(fieldName) не может быть пустым")
        } else if sanitized.count < 2 {
            errors.append("\(fieldName) должно содержать минимум 2 символа")
        } else if sanitized.count > maxNameLength {
            errors.append("\(fieldName) не может содержать более \(maxNameLength) символов")
        }
        
        // Проверка на допустимые символы для имени
        let allowedCharacters = CharacterSet.letters
            .union(.whitespaces)
            .union(.punctuationCharacters)
            .union(CharacterSet(charactersIn: "'-"))
        
        if sanitized.rangeOfCharacter(from: allowedCharacters.inverted) != nil {
            errors.append("\(fieldName) содержит недопустимые символы")
        }
        
        // Проверка на опасные паттерны
        if containsDangerousPatterns(sanitized) {
            errors.append("\(fieldName) содержит недопустимые символы или код")
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors)
    }
    
    /// Безопасная валидация email
    static func validateSecureEmail(_ email: String) -> ValidationResult {
        let sanitized = sanitizeString(email).lowercased()
        
        var errors: [String] = []
        
        if sanitized.isEmpty {
            errors.append("Email не может быть пустым")
        } else if sanitized.count > maxEmailLength {
            errors.append("Email слишком длинный")
        }
        
        // Базовая проверка формата email
        let emailRegex = "^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}$"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        
        if !emailPredicate.evaluate(with: sanitized) {
            errors.append("Некорректный формат email")
        }
        
        // Проверка на опасные паттерны
        if containsDangerousPatterns(sanitized) {
            errors.append("Email содержит недопустимые символы")
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors)
    }
    
    /// Безопасная валидация номера телефона
    static func validateSecurePhone(_ phone: String) -> ValidationResult {
        let sanitized = sanitizeString(phone)
        
        var errors: [String] = []
        
        if sanitized.isEmpty {
            errors.append("Номер телефона не может быть пустым")
        } else if sanitized.count > maxPhoneLength {
            errors.append("Номер телефона слишком длинный")
        }
        
        // Очистка номера телефона от форматирования
        let cleanPhone = sanitized.replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "(", with: "")
            .replacingOccurrences(of: ")", with: "")
            .replacingOccurrences(of: "+", with: "")
        
        // Проверка на числовые символы
        if !cleanPhone.allSatisfy({ $0.isNumber }) {
            errors.append("Номер телефона может содержать только цифры и символы форматирования")
        }
        
        // Проверка длины очищенного номера
        if cleanPhone.count < 10 || cleanPhone.count > 15 {
            errors.append("Номер телефона должен содержать от 10 до 15 цифр")
        }
        
        // Проверка на опасные паттерны
        if containsDangerousPatterns(sanitized) {
            errors.append("Номер телефона содержит недопустимые символы")
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors)
    }
    
    /// Безопасная валидация цены
    static func validateSecurePrice(_ priceString: String, fieldName: String) -> ValidationResult {
        let sanitized = sanitizeString(priceString)
        
        var errors: [String] = []
        
        if sanitized.isEmpty {
            errors.append("\(fieldName) не может быть пустой")
        }
        
        // Проверка на числовой формат
        guard let price = Double(sanitized) else {
            errors.append("\(fieldName) должна быть числом")
            return ValidationResult(isValid: false, errors: errors)
        }
        
        if price < 0 {
            errors.append("\(fieldName) не может быть отрицательной")
        }
        
        if price > 1000000 {
            errors.append("\(fieldName) слишком большая (максимум 1,000,000)")
        }
        
        // Проверка на разумное количество десятичных знаков
        let decimalParts = sanitized.components(separatedBy: ".")
        if decimalParts.count > 1 && decimalParts[1].count > 2 {
            errors.append("\(fieldName) не может иметь более 2 десятичных знаков")
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors)
    }
    
    /// Безопасная валидация описания
    static func validateSecureDescription(_ description: String) -> ValidationResult {
        let sanitized = sanitizeString(description)
        
        var errors: [String] = []
        
        if sanitized.count > maxDescriptionLength {
            errors.append("Описание слишком длинное (максимум \(maxDescriptionLength) символов)")
        }
        
        // Проверка на опасные паттерны
        if containsDangerousPatterns(sanitized) {
            errors.append("Описание содержит недопустимые символы или код")
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors)
    }
    
    // MARK: - Вспомогательные методы
    
    /// Очистка строки от потенциально опасных символов
    nonisolated static func sanitizeString(_ input: String) -> String {
        return input.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    /// Проверка на наличие опасных паттернов
    private static func containsDangerousPatterns(_ input: String) -> Bool {
        let lowercased = input.lowercased()
        return dangerousPatterns.contains { pattern in
            lowercased.contains(pattern.lowercased())
        }
    }
    
    /// Проверка на SQL инъекции
    private static func containsSQLInjection(_ input: String) -> Bool {
        let sqlPatterns = [
            "' OR '1'='1", "' OR 1=1", "'; DROP TABLE", "'; DELETE FROM",
            "UNION SELECT", "INSERT INTO", "UPDATE SET", "OR 1=1",
            "AND 1=1", "' UNION", "' OR 1", "' AND 1", "--", "/*", "*/"
        ]
        
        let lowercased = input.lowercased()
        return sqlPatterns.contains { pattern in
            lowercased.contains(pattern.lowercased())
        }
    }
    
    /// Проверка на XSS атаки
    private static func containsXSS(_ input: String) -> Bool {
        let xssPatterns = [
            "<script", "</script>", "javascript:", "vbscript:", "onload=",
            "onerror=", "onclick=", "onmouseover=", "eval(", "alert(",
            "document.cookie", "innerHTML", "outerHTML"
        ]
        
        let lowercased = input.lowercased()
        return xssPatterns.contains { pattern in
            lowercased.contains(pattern.lowercased())
        }
    }
    
    /// Безопасная валидация имени файла
    static func validateFileName(_ fileName: String) -> ValidationResult {
        let sanitized = sanitizeString(fileName)
        
        var errors: [String] = []
        
        if sanitized.isEmpty {
            errors.append("Имя файла не может быть пустым")
        } else if sanitized.count > maxFileNameLength {
            errors.append("Имя файла слишком длинное")
        }
        
        // Проверка на недопустимые символы для имени файла
        let invalidChars = CharacterSet(charactersIn: "<>:\"/\\|?*")
        if sanitized.rangeOfCharacter(from: invalidChars) != nil {
            errors.append("Имя файла содержит недопустимые символы")
        }
        
        // Проверка на системные имена файлов
        let systemNames = ["CON", "PRN", "AUX", "NUL", "COM1", "COM2", "COM3", "COM4", "COM5", "COM6", "COM7", "COM8", "COM9", "LPT1", "LPT2", "LPT3", "LPT4", "LPT5", "LPT6", "LPT7", "LPT8", "LPT9"]
        if systemNames.contains(sanitized.uppercased()) {
            errors.append("Недопустимое системное имя файла")
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors)
    }
    
    // MARK: - Комплексные валидации
    
    /// Безопасная валидация данных клиента
    static func validateSecureClient(firstName: String, lastName: String, phone: String, email: String, instagram: String) -> [ValidationResult] {
        return [
            validateSecureName(firstName, fieldName: "Имя"),
            validateSecureName(lastName, fieldName: "Фамилия"),
            validateSecurePhone(phone),
            validateSecureEmail(email),
            validateSecureInput(instagram, fieldName: "Instagram", maxLength: 30)
        ]
    }
    
    /// Безопасная валидация данных продукта
    static func validateSecureProduct(name: String, brand: String, category: String, size: String, purchasePrice: String, sellingPrice: String, currentStock: String) -> [ValidationResult] {
        return [
            validateSecureName(name, fieldName: "Название"),
            validateSecureName(brand, fieldName: "Бренд"),
            validateSecureName(category, fieldName: "Категория"),
            validateSecureInput(size, fieldName: "Размер", maxLength: 50),
            validateSecurePrice(purchasePrice, fieldName: "Цена покупки"),
            validateSecurePrice(sellingPrice, fieldName: "Цена продажи"),
            validateSecureInput(currentStock, fieldName: "Количество", maxLength: 10)
        ]
    }
}

// MARK: - ValidationResult Extension для безопасности

extension ValidationResult {
    /// Безопасно объединяет результаты валидации
    static func secureCombineResults(_ results: [ValidationResult]) -> ValidationResult {
        let allErrors = results.flatMap { $0.errors }
        let sanitizedErrors = allErrors.map { SecurityValidationService.sanitizeString($0) }
        
        return ValidationResult(isValid: allErrors.isEmpty, errors: sanitizedErrors)
    }
} 