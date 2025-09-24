//
//  ClientsViewModelTests.swift
//  GumirovaTests
//
//  Updated by Codex on 2025-09-22.
//

import XCTest
@testable import Gumirova

@MainActor
final class ClientsViewModelTests: XCTestCase {
    private var dataStore: MockClientsDataStore!
    private var errorHandler: MockErrorHandlingService!
    private var viewModel: ClientsViewModel!
    
    override func setUpWithError() throws {
        dataStore = MockClientsDataStore(clients: Self.sampleClients)
        errorHandler = MockErrorHandlingService()
        viewModel = ClientsViewModel(
            dataService: dataStore,
            validationService: ValidationService.shared,
            errorService: errorHandler,
            loadOnInit: false
        )
    }
    
    override func tearDownWithError() throws {
        viewModel = nil
        errorHandler = nil
        dataStore = nil
    }
    
    func testLoadAllDataPopulatesClients() async {
        // When
        await viewModel.loadAllData()
        
        // Then
        XCTAssertEqual(viewModel.clients.count, Self.sampleClients.count)
        XCTAssertEqual(viewModel.filteredClients.count, Self.sampleClients.count)
    }
    
    func testSearchFiltersByLastName() async {
        // Given
        await viewModel.loadAllData()
        
        // When
        viewModel.searchText = "Петренко"
        await waitForSearchDebounce()
        let filtered = viewModel.filteredClients
        
        // Then
        XCTAssertEqual(filtered.count, 1)
        XCTAssertEqual(filtered.first?.lastName, "Петренко")
    }
    
    func testAddClientPersistsAndSaves() async {
        // Given
        await viewModel.loadAllData()
        let initialCount = viewModel.clients.count
        let newClient = Client(
            id: UUID(),
            firstName: "Марія",
            lastName: "Іваненко",
            phone: "+380991234578",
            email: "maria@example.com",
            instagram: "maria_beauty",
            country: "Україна",
            city: "Київ",
            npAddress: "Відділення 1"
        )
        
        // When
        await viewModel.addClient(newClient)
        
        // Then
        XCTAssertEqual(viewModel.clients.count, initialCount + 1)
        XCTAssertEqual(dataStore.saveCallCount, 1)
        XCTAssertTrue(dataStore.storedClients.contains(where: { $0.id == newClient.id }))
        XCTAssertEqual(viewModel.loadingState, .success)
        XCTAssertTrue(errorHandler.handledErrors.isEmpty)
    }
    
    func testAddClientValidationFailureDoesNotSave() async {
        // Given
        await viewModel.loadAllData()
        let initialCount = viewModel.clients.count
        let invalidClient = Client(
            id: UUID(),
            firstName: "",
            lastName: "Тестовий",
            phone: "invalid",
            country: "Україна",
            city: "Львів",
            npAddress: "Відділення 2"
        )
        
        // When
        await viewModel.addClient(invalidClient)
        
        // Then
        XCTAssertEqual(viewModel.clients.count, initialCount)
        XCTAssertEqual(dataStore.saveCallCount, 0)
        XCTAssertTrue(viewModel.loadingState.isError)
        XCTAssertTrue(errorHandler.handledErrors.contains(where: { error in
            if case .validationError = error { return true }
            return false
        }))
    }
    
    func testRefreshReloadsFromDataStore() async {
        // Given
        await viewModel.loadAllData()
        let newClients = [Client(
            id: UUID(),
            firstName: "Оксана",
            lastName: "Коваль",
            phone: "+380997654321",
            country: "Україна",
            city: "Одеса",
            npAddress: "Відділення 3"
        )]
        dataStore.clients = newClients
        
        // When
        await viewModel.refresh()
        
        // Then
        XCTAssertEqual(viewModel.clients.count, 1)
        XCTAssertEqual(viewModel.clients.first?.firstName, "Оксана")
    }
    
    // MARK: - Helpers
    private func waitForSearchDebounce() async {
        try? await Task.sleep(nanoseconds: 600_000_000)
    }
    
    private static var sampleClients: [Client] {
        [
            Client(
                id: UUID(),
                firstName: "Анна",
                lastName: "Петренко",
                phone: "+380991234567",
                email: "anna@example.com",
                instagram: "anna_beauty",
                country: "Україна",
                city: "Київ",
                npAddress: "Відділення 1"
            ),
            Client(
                id: UUID(),
                firstName: "Іван",
                lastName: "Сидоренко",
                phone: "+380981234567",
                email: "ivan@example.com",
                instagram: nil,
                country: "Україна",
                city: "Львів",
                npAddress: "Відділення 5"
            ),
            Client(
                id: UUID(),
                firstName: "Олена",
                lastName: "Кравченко",
                phone: "+380671234567",
                email: "olena@example.com",
                instagram: "olena_style",
                country: "Україна",
                city: "Одеса",
                npAddress: "Відділення 10"
            )
        ]
    }
}

// MARK: - Test Doubles
final class MockClientsDataStore: ClientsDataStore {
    var clients: [Client]
    private(set) var saveCallCount = 0
    private(set) var storedClients: [Client]
    
    init(clients: [Client]) {
        self.clients = clients
        self.storedClients = clients
    }
    
    func loadClients() -> [Client] {
        clients
    }
    
    func saveClients(_ clients: [Client]) {
        saveCallCount += 1
        self.clients = clients
        storedClients = clients
    }
}

final class MockErrorHandlingService: ClientErrorHandlingService {
    private(set) var handledErrors: [AppError] = []
    
    func handleError(_ error: AppError) {
        handledErrors.append(error)
    }
}
