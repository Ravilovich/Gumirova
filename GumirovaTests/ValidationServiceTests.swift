//
//  ValidationServiceTests.swift
//  GumirovaTests
//
//  Created by Ренат Гумиров on 01.07.2025.
//

import XCTest
@testable import Gumirova

final class ValidationServiceTests: XCTestCase {
    
    var validationService: ValidationService!
    
    override func setUpWithError() throws {
        validationService = ValidationService.shared
    }
    
    override func tearDownWithError() throws {
        validationService = nil
    }
    
    // MARK: - Phone Validation Tests
    func testPhoneValidation_ValidUkrainianNumber() {
        // Given
        let validNumbers = ["+380991234567", "380991234567", "0991234567"]
        
        // When & Then
        for number in validNumbers {
            let result = validationService.validatePhone(number)
            XCTAssertTrue(result.isValid, "Phone \(number) should be valid")
        }
    }
    
    func testPhoneValidation_InvalidNumbers() {
        // Given
        let invalidNumbers = ["", "123", "+1234567890", "abc123", "38099123456"]
        
        // When & Then
        for number in invalidNumbers {
            let result = validationService.validatePhone(number)
            XCTAssertFalse(result.isValid, "Phone \(number) should be invalid")
        }
    }
    
    // MARK: - Email Validation Tests
    func testEmailValidation_ValidEmails() {
        // Given
        let validEmails = ["", "test@example.com", "user.name@domain.co.uk", "test123@gmail.com"]
        
        // When & Then
        for email in validEmails {
            let result = validationService.validateEmail(email)
            XCTAssertTrue(result.isValid, "Email \(email) should be valid")
        }
    }
    
    func testEmailValidation_InvalidEmails() {
        // Given
        let invalidEmails = ["invalid", "@domain.com", "test@"]
        
        // When & Then
        for email in invalidEmails {
            let result = validationService.validateEmail(email)
            XCTAssertFalse(result.isValid, "Email \(email) should be invalid")
        }
    }
    
    // MARK: - Name Validation Tests
    func testNameValidation_ValidNames() {
        // Given
        let validNames = ["Анна", "John", "Мария-Елизавета", "O'Connor"]
        
        // When & Then
        for name in validNames {
            let result = validationService.validateName(name, fieldName: "Ім'я")
            XCTAssertTrue(result.isValid, "Name \(name) should be valid")
        }
    }
    
    func testNameValidation_InvalidNames() {
        // Given
        let invalidNames = ["", "A", "123", "Name123", String(repeating: "A", count: 51)]
        
        // When & Then
        for name in invalidNames {
            let result = validationService.validateName(name, fieldName: "Ім'я")
            XCTAssertFalse(result.isValid, "Name \(name) should be invalid")
        }
    }
    
    // MARK: - Price Validation Tests
    func testPriceValidation_ValidPrices() {
        // Given
        let validPrices = ["0", "100", "999.99", "50.5"]
        
        // When & Then
        for price in validPrices {
            let result = validationService.validatePrice(price, fieldName: "Ціна")
            XCTAssertTrue(result.isValid, "Price \(price) should be valid")
        }
    }
    
    func testPriceValidation_InvalidPrices() {
        // Given
        let invalidPrices = ["", "-1", "abc", "9999999"]
        
        // When & Then
        for price in invalidPrices {
            let result = validationService.validatePrice(price, fieldName: "Ціна")
            XCTAssertFalse(result.isValid, "Price \(price) should be invalid")
        }
    }
    
    // MARK: - Instagram Validation Tests
    func testInstagramValidation_ValidUsernames() {
        // Given
        let validUsernames = ["", "@username", "username", "user.name", "user_123"]
        
        // When & Then
        for username in validUsernames {
            let result = validationService.validateInstagram(username)
            XCTAssertTrue(result.isValid, "Instagram \(username) should be valid")
        }
    }
    
    func testInstagramValidation_InvalidUsernames() {
        // Given
        let invalidUsernames = ["user name", "@user@name", "user-name"]
        
        // When & Then
        for username in invalidUsernames {
            let result = validationService.validateInstagram(username)
            XCTAssertFalse(result.isValid, "Instagram \(username) should be invalid")
        }
    }
    
    // MARK: - Composite Validation Tests
    func testClientValidation_AllValid() {
        // Given
        let firstName = "Анна"
        let lastName = "Петренко"
        let phone = "+380991234567"
        let email = "anna@example.com"
        let instagram = "@anna_beauty"
        
        // When
        let results = validationService.validateClient(
            firstName: firstName,
            lastName: lastName,
            phone: phone,
            email: email,
            instagram: instagram
        )
        
        // Then
        XCTAssertTrue(results.allSatisfy { $0.isValid }, "All client fields should be valid")
    }
    
    func testClientValidation_SomeInvalid() {
        // Given
        let firstName = "" // Invalid
        let lastName = "Петренко"
        let phone = "invalid" // Invalid
        let email = "anna@example.com"
        let instagram = "@anna_beauty"
        
        // When
        let results = validationService.validateClient(
            firstName: firstName,
            lastName: lastName,
            phone: phone,
            email: email,
            instagram: instagram
        )
        
        // Then
        let invalidResults = results.filter { !$0.isValid }
        XCTAssertEqual(invalidResults.count, 2, "Should have 2 invalid fields")
    }
} 