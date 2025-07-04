//
//  ValidationService.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 01.07.2025.
//

import Foundation
import SwiftUI

// MARK: - Validation Result
enum ValidationResult {
    case valid
    case invalid(String)
    
    var isValid: Bool {
        switch self {
        case .valid:
            return true
        case .invalid:
            return false
        }
    }
    
    var errorMessage: String? {
        switch self {
        case .valid:
            return nil
        case .invalid(let message):
            return message
        }
    }
}

// MARK: - Input Validation Service
class ValidationService {
    static let shared = ValidationService()
    
    private init() {}
    
    // MARK: - Phone Validation
    func validatePhone(_ phone: String) -> ValidationResult {
        let trimmedPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedPhone.isEmpty else {
            return .invalid("Номер телефону не може бути порожнім")
        }
        
        // Украинский формат: +380XXXXXXXXX или 0XXXXXXXXX
        let phoneRegex = "^(\\+380|380|0)[0-9]{9}$"
        let phonePredicate = NSPredicate(format: "SELF MATCHES %@", phoneRegex)
        
        guard phonePredicate.evaluate(with: trimmedPhone) else {
            return .invalid("Некоректний формат номера телефону")
        }
        
        return .valid
    }
    
    // MARK: - Email Validation
    func validateEmail(_ email: String) -> ValidationResult {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedEmail.isEmpty else {
            return .valid // Email необязательный
        }
        
        let emailRegex = "^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        
        guard emailPredicate.evaluate(with: trimmedEmail) else {
            return .invalid("Некоректний формат email адреси")
        }
        
        return .valid
    }
    
    // MARK: - Name Validation
    func validateName(_ name: String, fieldName: String) -> ValidationResult {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedName.isEmpty else {
            return .invalid("\(fieldName) не може бути порожнім")
        }
        
        guard trimmedName.count >= 2 else {
            return .invalid("\(fieldName) повинно містити мінімум 2 символи")
        }
        
        guard trimmedName.count <= 50 else {
            return .invalid("\(fieldName) не може перевищувати 50 символів")
        }
        
        // Только буквы, пробелы, дефисы и апострофы
        let nameRegex = "^[А-Яа-яЁёA-Za-z\\s\\-']+$"
        let namePredicate = NSPredicate(format: "SELF MATCHES %@", nameRegex)
        
        guard namePredicate.evaluate(with: trimmedName) else {
            return .invalid("\(fieldName) може містити тільки літери, пробіли та дефіси")
        }
        
        return .valid
    }
    
    // MARK: - Instagram Validation
    func validateInstagram(_ instagram: String) -> ValidationResult {
        let trimmedInstagram = instagram.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedInstagram.isEmpty else {
            return .valid // Instagram необязательный
        }
        
        // Instagram username format
        let instagramRegex = "^@?[A-Za-z0-9._]+$"
        let instagramPredicate = NSPredicate(format: "SELF MATCHES %@", instagramRegex)
        
        guard instagramPredicate.evaluate(with: trimmedInstagram) else {
            return .invalid("Некоректний формат Instagram username")
        }
        
        return .valid
    }
    
    // MARK: - Product Name Validation
    func validateProductName(_ name: String) -> ValidationResult {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedName.isEmpty else {
            return .invalid("Назва товару не може бути порожньою")
        }
        
        guard trimmedName.count >= 2 else {
            return .invalid("Назва товару повинна містити мінімум 2 символи")
        }
        
        guard trimmedName.count <= 100 else {
            return .invalid("Назва товару не може перевищувати 100 символів")
        }
        
        return .valid
    }
    
    // MARK: - Price Validation
    func validatePrice(_ priceString: String, fieldName: String) -> ValidationResult {
        let trimmedPrice = priceString.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedPrice.isEmpty else {
            return .invalid("\(fieldName) не може бути порожньою")
        }
        
        guard let price = Double(trimmedPrice) else {
            return .invalid("\(fieldName) повинна бути числом")
        }
        
        guard price >= 0 else {
            return .invalid("\(fieldName) не може бути від'ємною")
        }
        
        guard price <= 999999 else {
            return .invalid("\(fieldName) занадто велика")
        }
        
        return .valid
    }
    
    // MARK: - Stock Validation
    func validateStock(_ stockString: String) -> ValidationResult {
        let trimmedStock = stockString.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedStock.isEmpty else {
            return .invalid("Кількість не може бути порожньою")
        }
        
        guard let stock = Int(trimmedStock) else {
            return .invalid("Кількість повинна бути цілим числом")
        }
        
        guard stock >= 0 else {
            return .invalid("Кількість не може бути від'ємною")
        }
        
        guard stock <= 999999 else {
            return .invalid("Кількість занадто велика")
        }
        
        return .valid
    }
    
    // MARK: - Composite Validation
    func validateClient(firstName: String, lastName: String, phone: String, email: String, instagram: String) -> [ValidationResult] {
        return [
            validateName(firstName, fieldName: "Ім'я"),
            validateName(lastName, fieldName: "Прізвище"),
            validatePhone(phone),
            validateEmail(email),
            validateInstagram(instagram)
        ]
    }
    
    func validateProduct(name: String, brand: String, category: String, size: String, purchasePrice: String, sellingPrice: String, currentStock: String) -> [ValidationResult] {
        return [
            validateProductName(name),
            validateName(brand, fieldName: "Бренд"),
            validateName(category, fieldName: "Категорія"),
            validateName(size, fieldName: "Розмір"),
            validatePrice(purchasePrice, fieldName: "Закупівельна ціна"),
            validatePrice(sellingPrice, fieldName: "Продажна ціна"),
            validateStock(currentStock)
        ]
    }
}

// MARK: - Validation Error Helper
extension ValidationResult {
    static func combineResults(_ results: [ValidationResult]) -> ValidationResult {
        let errors = results.compactMap { result in
            if case .invalid(let message) = result {
                return message
            }
            return nil
        }
        
        if errors.isEmpty {
            return .valid
        } else {
            return .invalid(errors.first ?? "Помилка валідації")
        }
    }
} 