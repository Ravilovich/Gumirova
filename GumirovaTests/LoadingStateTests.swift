//
//  LoadingStateTests.swift
//  GumirovaTests
//
//  Created by Ренат Гумиров on 01.07.2025.
//

import XCTest
@testable import Gumirova

final class LoadingStateTests: XCTestCase {
    
    // MARK: - LoadingState Tests
    func testLoadingState_Idle() {
        // Given
        let state = LoadingState.idle
        
        // Then
        XCTAssertFalse(state.isLoading)
        XCTAssertFalse(state.isError)
        XCTAssertNil(state.errorMessage)
    }
    
    func testLoadingState_Loading() {
        // Given
        let state = LoadingState.loading
        
        // Then
        XCTAssertTrue(state.isLoading)
        XCTAssertFalse(state.isError)
        XCTAssertNil(state.errorMessage)
    }
    
    func testLoadingState_Success() {
        // Given
        let state = LoadingState.success
        
        // Then
        XCTAssertFalse(state.isLoading)
        XCTAssertFalse(state.isError)
        XCTAssertNil(state.errorMessage)
    }
    
    func testLoadingState_Error() {
        // Given
        let errorMessage = "Test error"
        let state = LoadingState.error(errorMessage)
        
        // Then
        XCTAssertFalse(state.isLoading)
        XCTAssertTrue(state.isError)
        XCTAssertEqual(state.errorMessage, errorMessage)
    }
    
    func testLoadingState_Equatable() {
        // Given
        let state1 = LoadingState.idle
        let state2 = LoadingState.idle
        let state3 = LoadingState.loading
        let error1 = LoadingState.error("Error 1")
        let error2 = LoadingState.error("Error 1")
        let error3 = LoadingState.error("Error 2")
        
        // Then
        XCTAssertEqual(state1, state2)
        XCTAssertNotEqual(state1, state3)
        XCTAssertEqual(error1, error2)
        XCTAssertNotEqual(error1, error3)
    }
    
    // MARK: - ValidationResult Tests
    func testValidationResult_Valid() {
        // Given
        let result = ValidationResult.valid
        
        // Then
        XCTAssertTrue(result.isValid)
        XCTAssertNil(result.errorMessage)
    }
    
    func testValidationResult_Invalid() {
        // Given
        let errorMessage = "Validation error"
        let result = ValidationResult.invalid(errorMessage)
        
        // Then
        XCTAssertFalse(result.isValid)
        XCTAssertEqual(result.errorMessage, errorMessage)
    }
    
    func testValidationResult_CombineResults_AllValid() {
        // Given
        let results = [
            ValidationResult.valid,
            ValidationResult.valid,
            ValidationResult.valid
        ]
        
        // When
        let combined = ValidationResult.combineResults(results)
        
        // Then
        XCTAssertTrue(combined.isValid)
    }
    
    func testValidationResult_CombineResults_SomeInvalid() {
        // Given
        let results = [
            ValidationResult.valid,
            ValidationResult.invalid("Error 1"),
            ValidationResult.invalid("Error 2")
        ]
        
        // When
        let combined = ValidationResult.combineResults(results)
        
        // Then
        XCTAssertFalse(combined.isValid)
        XCTAssertEqual(combined.errorMessage, "Error 1")
    }
    
    func testValidationResult_CombineResults_Empty() {
        // Given
        let results: [ValidationResult] = []
        
        // When
        let combined = ValidationResult.combineResults(results)
        
        // Then
        XCTAssertTrue(combined.isValid)
    }
} 