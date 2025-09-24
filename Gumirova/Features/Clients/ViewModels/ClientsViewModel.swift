import SwiftUI
import Combine

protocol ClientsDataStore {
    func loadClients() -> [Client]
    func saveClients(_ clients: [Client])
}

protocol ClientValidatingService {
    func validateClient(
        firstName: String,
        lastName: String,
        phone: String,
        email: String,
        instagram: String
    ) -> [String: ValidationResult]
    func validateAll(_ results: [ValidationResult]) -> ValidationResult
    func validateName(_ name: String, fieldName: String) -> ValidationResult
    func validatePhone(_ phone: String) -> ValidationResult
    func validateEmail(_ email: String) -> ValidationResult
    func validateInstagram(_ instagram: String) -> ValidationResult
}

protocol ClientErrorHandlingService {
    func handleError(_ error: AppError)
}

@MainActor
class ClientsViewModel: BaseViewModel {
    @Published var clients: [Client] = []
    @Published var searchText: String = ""
    @Published var showingAddClient: Bool = false
    @Published var selectedClient: Client? = nil
    // isRefreshing наследуется из BaseViewModel
    
    // Локальные состояния для работы без синхронизации
    @Published var isOnline: Bool = true
    @Published var pendingChanges: Int = 0
    
    // Performance optimizations
    private var searchDebouncer = Debouncer(delay: 0.5)
    private var cachedFilteredClients: [Client] = []
    private var lastSearchText: String = ""
    
    private let dataService: ClientsDataStore
    private let validationService: ClientValidatingService
    private let errorService: ClientErrorHandlingService

    init(
        dataService: ClientsDataStore = DataService.shared,
        validationService: ClientValidatingService = ValidationService.shared,
        errorService: ClientErrorHandlingService = ErrorHandlingService.shared,
        loadOnInit: Bool = true
    ) {
        self.dataService = dataService
        self.validationService = validationService
        self.errorService = errorService
        super.init()
        setupSubscriptions()
        if loadOnInit {
            Task { await loadAllData() }
        }
    }
    
    // MARK: - Setup
    private func setupSubscriptions() {
        // Search text debouncing
        $searchText
            .dropFirst()
            .sink { [weak self] searchText in
                self?.searchDebouncer.debounce {
                    self?.performSearch(searchText)
                }
            }
            .store(in: &cancellables)
        
        // Data restoration notification
        NotificationCenter.default.publisher(for: .dataRestored)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.handleDataRestored()
            }
            .store(in: &cancellables)
    }
    
    private func handleDataRestored() {
        print("👥 ClientsViewModel получил уведомление о восстановлении данных")
        
        Task {
            await loadAllData()
        }
    }
    
    // MARK: - Data Loading
    func loadAllData() async {
        await withLoading("Загрузка клиентов") {
            let loadedClients = self.dataService.loadClients()
            await MainActor.run {
                self.clients = loadedClients
                self.updateCachedFilteredClients()
            }
            print("👥 Загружено \(loadedClients.count) клиентов")
        }
    }
    
    func loadClientsIfNeeded() {
        if clients.isEmpty {
            Task { await loadAllData() }
        }
    }
    
    func retryLoading() {
        Task { await loadAllData() }
    }
    
    func refresh() async {
        await refreshData()
    }
    
    private func refreshData() async {
        guard !isRefreshing else { return }
        
        isRefreshing = true
        defer { isRefreshing = false }
        
        await withLoading("Обновление данных") {
            let refreshedClients = self.dataService.loadClients()
            await MainActor.run {
                self.clients = refreshedClients
                self.updateCachedFilteredClients()
            }
            print("🔄 Данные клиентов обновлены")
        }
    }
    
    // MARK: - Search and Filter
    private func performSearch(_ searchText: String) {
        lastSearchText = searchText
        updateCachedFilteredClients()
    }
    
    private func updateCachedFilteredClients() {
        if searchText.isEmpty {
            cachedFilteredClients = clients
        } else {
            cachedFilteredClients = clients.filter { client in
                client.fullName.localizedCaseInsensitiveContains(searchText) ||
                (client.email?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                client.phone.localizedCaseInsensitiveContains(searchText) ||
                (client.comment?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
    }
    
    var filteredClients: [Client] {
        return cachedFilteredClients
    }
    
    func searchClients(by text: String) -> [Client] {
        if text.isEmpty {
            return clients
        }
        
        return clients.filter { client in
            client.fullName.localizedCaseInsensitiveContains(text) ||
            (client.email?.localizedCaseInsensitiveContains(text) ?? false) ||
            client.phone.localizedCaseInsensitiveContains(text) ||
            (client.comment?.localizedCaseInsensitiveContains(text) ?? false)
        }
    }
    
    // MARK: - Client Management
    func addClient(_ client: Client) async {
        await withLoading("Добавление клиента") {
            // Validate client
            let validationResults = self.validationService.validateClient(
                firstName: client.firstName,
                lastName: client.lastName,
                phone: client.phone,
                email: client.email ?? "",
                instagram: client.instagram ?? ""
            )
            
            let allValid = validationResults.values.allSatisfy { $0.isValid }
            if !allValid {
                let errors = validationResults.values.compactMap { result in
                    result.isValid ? nil : result.errors.first
                }
                throw AppError.validationError(errors.joined(separator: ", "))
            }
            
            await MainActor.run {
                self.clients.append(client)
                self.saveClients()
                self.updateCachedFilteredClients()
            }
            
            print("➕ Добавлен клиент: \(client.fullName)")
        }
    }
    
    func updateClient(_ client: Client) async {
        await withLoading("Обновление клиента") {
            // Validate client
            let validationResults = self.validationService.validateClient(
                firstName: client.firstName,
                lastName: client.lastName,
                phone: client.phone,
                email: client.email ?? "",
                instagram: client.instagram ?? ""
            )
            
            let allValid = validationResults.values.allSatisfy { $0.isValid }
            if !allValid {
                let errors = validationResults.values.compactMap { result in
                    result.isValid ? nil : result.errors.first
                }
                throw AppError.validationError(errors.joined(separator: ", "))
            }
            
            await MainActor.run {
                if let index = self.clients.firstIndex(where: { $0.id == client.id }) {
                    self.clients[index] = client
                    self.saveClients()
                    self.updateCachedFilteredClients()
                }
            }
            
            print("✏️ Обновлен клиент: \(client.fullName)")
        }
    }
    
    func deleteClient(_ client: Client) async {
        await withLoading("Удаление клиента") {
            await MainActor.run {
                self.clients.removeAll { $0.id == client.id }
                self.saveClients()
                self.updateCachedFilteredClients()
            }
            
            print("🗑️ Удален клиент: \(client.fullName)")
        }
    }
    
    private func saveClients() {
        dataService.saveClients(clients)
    }
    
    // MARK: - Statistics
    var totalClients: Int {
        clients.count
    }
    
    var birthdaysThisMonth: [Client] {
        let calendar = Calendar.current
        let currentMonth = calendar.component(.month, from: Date())
        
        return clients.filter { client in
            guard let birthday = client.birthDate else { return false }
            let birthdayMonth = calendar.component(.month, from: birthday)
            return birthdayMonth == currentMonth
        }
    }
    
    var newClientsThisMonth: [Client] {
        let calendar = Calendar.current
        let currentMonth = calendar.component(.month, from: Date())
        let currentYear = calendar.component(.year, from: Date())
        
        return clients.filter { client in
            let createdAt = client.createdAt
            let createdMonth = calendar.component(.month, from: createdAt)
            let createdYear = calendar.component(.year, from: createdAt)
            return createdMonth == currentMonth && createdYear == currentYear
        }
    }
    
    var topClients: [Client] {
        // Возвращаем первых 5 клиентов (можно добавить логику по активности)
        return Array(clients.prefix(5))
    }
    
    func getClientStatistics() -> ClientStatistics {
        return ClientStatistics(
            totalClients: totalClients,
            birthdaysThisMonth: birthdaysThisMonth.count,
            newClientsThisMonth: newClientsThisMonth.count,
            topClients: topClients
        )
    }
    
    // MARK: - Client Operations
    func getClient(by id: UUID) -> Client? {
        return clients.first { $0.id == id }
    }
    
    func getClientsByBirthday(in month: Int) -> [Client] {
        let calendar = Calendar.current
        
        return clients.filter { client in
            guard let birthday = client.birthDate else { return false }
            let birthdayMonth = calendar.component(.month, from: birthday)
            return birthdayMonth == month
        }
    }
    
    func getClientsByCreationDate(from startDate: Date, to endDate: Date) -> [Client] {
        return clients.filter { client in
            let createdAt = client.createdAt
            return createdAt >= startDate && createdAt <= endDate
        }
    }
    
    func updateClientLastVisit(_ clientId: UUID, date: Date) {
        // Для совместимости - в реальности нужно обновлять через visits
        print("📅 Обновлена дата последнего посещения клиента")
    }
    
    func addClientNote(_ clientId: UUID, note: String) {
        // Для совместимости - в реальности нужно обновлять через comment
        print("📝 Добавлена заметка к клиенту")
    }
    
    // MARK: - Sorting
    func sortClientsByName() -> [Client] {
        return clients.sorted(by: { $0.fullName < $1.fullName })
    }
    
    func sortClientsByLastVisit() -> [Client] {
        return clients.sorted(by: { client1, client2 in
            guard let date1 = client1.lastVisit, let date2 = client2.lastVisit else {
                return client1.lastVisit != nil
            }
            return date1 > date2
        })
    }
    
    func sortClientsByCreationDate() -> [Client] {
        return clients.sorted(by: { $0.createdAt > $1.createdAt })
    }
    
    // MARK: - Validation
    func validateClient(_ client: Client) -> ValidationResult {
        return validationService.validateAll([
            validationService.validateName(client.firstName, fieldName: "Имя"),
            validationService.validateName(client.lastName, fieldName: "Фамилия"),
            validationService.validatePhone(client.phone),
            validationService.validateEmail(client.email ?? ""),
            validationService.validateInstagram(client.instagram ?? "")
        ])
    }
    
    // MARK: - Backup and Restore
    func exportClients() -> Data? {
        do {
            let jsonData = try JSONEncoder().encode(clients)
            return jsonData
        } catch {
            errorService.handleError(AppError.dataError("Ошибка экспорта клиентов: \(error.localizedDescription)"))
            return nil
        }
    }
    
    func importClients(from data: Data) -> Bool {
        do {
            let importedClients = try JSONDecoder().decode([Client].self, from: data)
            clients = importedClients
            saveClients()
            updateCachedFilteredClients()
            print("✅ Импортировано \(importedClients.count) клиентов")
            return true
        } catch {
            errorService.handleError(AppError.dataError("Ошибка импорта клиентов: \(error.localizedDescription)"))
            return false
        }
    }
    
    // MARK: - Data Cleanup
    func clearAllData() async {
        await withLoading("Очистка данных") {
            await MainActor.run {
                self.clients.removeAll()
                self.saveClients()
                self.updateCachedFilteredClients()
            }
            print("🗑️ Все данные клиентов очищены")
        }
    }
    
    func removeOldClients(olderThan date: Date) async {
        await withLoading("Удаление старых клиентов") {
            let initialCount = self.clients.count
            
            await MainActor.run {
                self.clients.removeAll { client in
                    let createdAt = client.createdAt
                    guard let lastVisit = client.lastVisit else {
                        return createdAt < date
                    }
                    return lastVisit < date
                }
                
                let removedCount = initialCount - self.clients.count
                if removedCount > 0 {
                    self.saveClients()
                    self.updateCachedFilteredClients()
                    print("🗑️ Удалено \(removedCount) старых клиентов")
                }
            }
        }
    }
    
    // MARK: - Performance Override
    override func performRefresh() async throws {
        let refreshedClients = dataService.loadClients()
        clients = refreshedClients
        updateCachedFilteredClients()
    }
}

// MARK: - Default Service Conformances
extension DataService: ClientsDataStore {}

extension ValidationService: ClientValidatingService {}

extension ErrorHandlingService: ClientErrorHandlingService {}

// MARK: - Supporting Types

struct ClientStatistics {
    let totalClients: Int
    let birthdaysThisMonth: Int
    let newClientsThisMonth: Int
    let topClients: [Client]
}

// MARK: - Extensions

extension ClientsViewModel {
    func getUpcomingBirthdays(daysAhead: Int = 7) -> [Client] {
        let calendar = Calendar.current
        let today = Date()
        
        return clients.filter { client in
            guard let birthday = client.birthDate else { return false }
            
            // Получаем день рождения в текущем году
            var birthdayThisYear = calendar.dateInterval(of: .year, for: today)!.start
            birthdayThisYear = calendar.date(byAdding: .month, value: calendar.component(.month, from: birthday) - 1, to: birthdayThisYear)!
            birthdayThisYear = calendar.date(byAdding: .day, value: calendar.component(.day, from: birthday) - 1, to: birthdayThisYear)!
            
            // Если день рождения уже прошел в этом году, берем следующий год
            if birthdayThisYear < today {
                birthdayThisYear = calendar.date(byAdding: .year, value: 1, to: birthdayThisYear)!
            }
            
            let daysUntilBirthday = calendar.dateComponents([.day], from: today, to: birthdayThisYear).day ?? 0
            
            return daysUntilBirthday >= 0 && daysUntilBirthday <= daysAhead
        }
    }
    
    func getClientsByInitial(_ initial: String) -> [Client] {
        return clients.filter { client in
            client.fullName.uppercased().hasPrefix(initial.uppercased())
        }
    }
    
    func getRecentClients(limit: Int = 10) -> [Client] {
        return clients.sorted(by: { $0.createdAt > $1.createdAt }).prefix(limit).map { $0 }
    }
} 
