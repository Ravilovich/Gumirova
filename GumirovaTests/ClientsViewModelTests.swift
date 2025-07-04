//
//  ClientsViewModelTests.swift
//  GumirovaTests
//
//  Created by Ренат Гумиров on 01.07.2025.
//

import XCTest
@testable import Gumirova

final class ClientsViewModelTests: XCTestCase {
    
    var viewModel: ClientsViewModel!
    
    override func setUpWithError() throws {
        viewModel = ClientsViewModel()
    }
    
    override func tearDownWithError() throws {
        viewModel = nil
    }
    
    // MARK: - Filtering Tests
    func testFilteredClients_EmptySearch() {
        // Given
        viewModel.searchText = ""
        
        // When
        let filtered = viewModel.filteredClients
        
        // Then
        XCTAssertEqual(filtered.count, viewModel.clients.count, "Empty search should return all clients")
    }
    
    func testFilteredClients_ByFirstName() {
        // Given
        viewModel.searchText = "Анна"
        
        // When
        let filtered = viewModel.filteredClients
        
        // Then
        XCTAssertTrue(filtered.allSatisfy { $0.firstName.localizedCaseInsensitiveContains("Анна") })
    }
    
    func testFilteredClients_ByLastName() {
        // Given
        viewModel.searchText = "Петренко"
        
        // When
        let filtered = viewModel.filteredClients
        
        // Then
        XCTAssertTrue(filtered.allSatisfy { $0.lastName.localizedCaseInsensitiveContains("Петренко") })
    }
    
    func testFilteredClients_ByPhone() {
        // Given
        viewModel.searchText = "+380991234567"
        
        // When
        let filtered = viewModel.filteredClients
        
        // Then
        XCTAssertTrue(filtered.allSatisfy { $0.phone.localizedCaseInsensitiveContains("+380991234567") })
    }
    
    func testFilteredClients_CaseInsensitive() {
        // Given
        viewModel.searchText = "анна" // lowercase
        
        // When
        let filtered = viewModel.filteredClients
        
        // Then
        XCTAssertTrue(filtered.count > 0, "Case insensitive search should find results")
    }
    
    func testFilteredClients_NoResults() {
        // Given
        viewModel.searchText = "NonexistentClient"
        
        // When
        let filtered = viewModel.filteredClients
        
        // Then
        XCTAssertTrue(filtered.isEmpty, "Non-existent search should return empty array")
    }
    
    // MARK: - Client Management Tests
    func testAddClient_ValidData() {
        // Given
        let initialCount = viewModel.clients.count
        let newClient = Client(
            id: UUID(),
            firstName: "Тест",
            lastName: "Тестовий",
            phone: "+380991111111",
            email: "test@test.com",
            instagram: "@test",
            birthDate: Date(),
            country: "Україна",
            city: "Київ",
            npAddress: "Відділення 1",
            comment: "Тестовий клієнт",
            photoURL: nil,
            visits: [],
            purchases: []
        )
        
        // When
        let result = viewModel.addClient(newClient)
        
        // Then
        XCTAssertTrue(result.isValid, "Valid client should be added successfully")
        XCTAssertEqual(viewModel.clients.count, initialCount + 1, "Client count should increase by 1")
    }
    
    func testAddClient_InvalidData() {
        // Given
        let initialCount = viewModel.clients.count
        let invalidClient = Client(
            id: UUID(),
            firstName: "", // Invalid empty name
            lastName: "Тестовий",
            phone: "invalid", // Invalid phone
            email: "test@test.com",
            instagram: "@test",
            birthDate: Date(),
            country: "Україна",
            city: "Київ",
            npAddress: "Відділення 1",
            comment: nil,
            photoURL: nil,
            visits: [],
            purchases: []
        )
        
        // When
        let result = viewModel.addClient(invalidClient)
        
        // Then
        XCTAssertFalse(result.isValid, "Invalid client should not be added")
        XCTAssertEqual(viewModel.clients.count, initialCount, "Client count should remain the same")
    }
    
    func testUpdateClient_ValidData() {
        // Given
        guard let existingClient = viewModel.clients.first else {
            XCTFail("No clients available for testing")
            return
        }
        
        var updatedClient = existingClient
        updatedClient.firstName = "UpdatedName"
        
        // When
        let result = viewModel.updateClient(updatedClient)
        
        // Then
        XCTAssertTrue(result.isValid, "Valid client update should succeed")
        
        let clientAfterUpdate = viewModel.clients.first { $0.id == existingClient.id }
        XCTAssertNotNil(clientAfterUpdate, "Client should exist after update")
        XCTAssertEqual(clientAfterUpdate?.firstName, "UpdatedName", "Client should be updated")
    }
    
    // MARK: - Loading State Tests
    func testInitialLoadingState() {
        // Given & When
        let newViewModel = ClientsViewModel()
        
        // Wait for loading to complete
        let expectation = XCTestExpectation(description: "Loading completes")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 2.0)
        
        // Then
        XCTAssertEqual(newViewModel.loadingState, .success, "Initial loading should complete successfully")
    }
    
    func testRefreshState() async {
        // Given
        viewModel.isRefreshing = false
        
        // When
        await viewModel.refresh()
        
        // Then
        XCTAssertFalse(viewModel.isRefreshing, "Refresh should complete and set isRefreshing to false")
    }
    
    // MARK: - Performance Tests
    func testFilteringPerformance() {
        // Given
        viewModel.searchText = "А"
        
        // When & Then
        measure {
            _ = viewModel.filteredClients
        }
    }
    
    func testClientAddingPerformance() {
        // Given
        let testClient = Client(
            id: UUID(),
            firstName: "Performance",
            lastName: "Test",
            phone: "+380991111111",
            email: "perf@test.com",
            instagram: nil,
            birthDate: Date(),
            country: "Україна",
            city: "Київ",
            npAddress: "",
            comment: nil,
            photoURL: nil,
            visits: [],
            purchases: []
        )
        
        // When & Then
        measure {
            _ = viewModel.addClient(testClient)
        }
    }
} 