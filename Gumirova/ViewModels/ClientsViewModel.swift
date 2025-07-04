import SwiftUI

class ClientsViewModel: ObservableObject {
    @Published var clients: [Client] = []
    @Published var searchText: String = ""
    @Published var showingAddClient: Bool = false
    @Published var selectedClient: Client? = nil
    @Published var loadingState: LoadingState = .idle
    @Published var isRefreshing = false

    init() {
        // Не загружаем данные в init - это может вызвать deadlock
        // Загрузка будет происходить при первом onAppear в View
        self.loadingState = .idle
        
        // Подписываемся на уведомления об очистке данных
        NotificationCenter.default.addObserver(
            forName: .dataCleared,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleDataCleared()
        }
    }
    
    func loadClientsIfNeeded() {
        // Загружаем данные только если они еще не загружены
        guard clients.isEmpty && loadingState == .idle else { return }
        loadClients()
    }
    
    private func loadClients() {
        loadingState = .loading
        
        // Синхронная загрузка - без искусственных задержек
        self.clients = DataService.shared.loadClients()
        // Больше никаких демо-данных - загружаем только реальные данные
        self.loadingState = .success
    }
    
    @MainActor
    func refresh() async {
        isRefreshing = true
        
        // Загружаем обновленные данные без задержек
        self.clients = DataService.shared.loadClients()
        // Больше никаких демо-данных - загружаем только реальные данные
        
        isRefreshing = false
    }
    
    func retryLoading() {
        loadClients()
    }
    

    
    func saveClients() {
        // Убираем изменение loadingState чтобы избежать deadlock
        DataService.shared.saveClients(clients)
    }
    
    func addClient(_ client: Client) -> ValidationResult {
        // Валидация данных клиента
        let validationResults = ValidationService.shared.validateClient(
            firstName: client.firstName,
            lastName: client.lastName,
            phone: client.phone,
            email: client.email ?? "",
            instagram: client.instagram ?? ""
        )
        
        let combinedResult = ValidationResult.combineResults(validationResults)
        
        if combinedResult.isValid {
            clients.append(client)
            saveClients()
            return .valid
        } else {
            return combinedResult
        }
    }
    
    func updateClient(_ client: Client) -> ValidationResult {
        // Валидация данных клиента
        let validationResults = ValidationService.shared.validateClient(
            firstName: client.firstName,
            lastName: client.lastName,
            phone: client.phone,
            email: client.email ?? "",
            instagram: client.instagram ?? ""
        )
        
        let combinedResult = ValidationResult.combineResults(validationResults)
        
        if combinedResult.isValid {
            guard let index = clients.firstIndex(where: { $0.id == client.id }),
                  index < clients.count else { 
                print("⚠️ Client not found or index out of range for update")
                return .invalid("Клієнт не знайдений для оновлення") 
            }
            
            if index < clients.count {
                clients[index] = client
                saveClients()
                return .valid
            }
        }
        
        return combinedResult
    }
    
    func refreshClients() {
        loadClients()
    }
    
    private func handleDataCleared() {
        print("🧹 ClientsViewModel: Получено уведомление об очистке данных")
        // Очищаем локальные данные
        clients = []
        loadingState = .idle
        print("✅ ClientsViewModel: Данные клиентов очищены из памяти")
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    var filteredClients: [Client] {
        if searchText.isEmpty { return clients }
        return clients.filter {
            $0.firstName.localizedCaseInsensitiveContains(searchText) ||
            $0.lastName.localizedCaseInsensitiveContains(searchText) ||
            $0.phone.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    func dateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter.string(from: date)
    }
} 