import Foundation
import SwiftUI
import Combine

//  Error Types
enum AppErrorType: String, CaseIterable {
    case network = "network"
    case validation = "validation"
    case data = "data"
    case permission = "permission"
    case authentication = "authentication"
    case storage = "storage"
    case unknown = "unknown"
    
    var displayName: String {
        switch self {
        case .network: return "Сетевая ошибка"
        case .validation: return "Ошибка валидации"
        case .data: return "Ошибка данных"
        case .permission: return "Ошибка разрешений"
        case .authentication: return "Ошибка авторизации"
        case .storage: return "Ошибка хранилища"
        case .unknown: return "Неизвестная ошибка"
        }
    }
    
    var icon: String {
        switch self {
        case .network: return "wifi.slash"
        case .validation: return "exclamationmark.triangle"
        case .data: return "doc.badge.xmark"
        case .permission: return "lock.shield"
        case .authentication: return "person.crop.circle.badge.xmark"
        case .storage: return "externaldrive.badge.xmark"
        case .unknown: return "questionmark.circle"
        }
    }
    
    var color: Color {
        switch self {
        case .network: return .orange
        case .validation: return .yellow
        case .data: return .red
        case .permission: return .purple
        case .authentication: return .red
        case .storage: return .orange
        case .unknown: return .gray
        }
    }
}

//  Error Model
// Используем AppError из BaseViewModel

// Error Handling Service
@MainActor
class ErrorHandlingService: ObservableObject {
    static let shared = ErrorHandlingService()
    
    @Published var currentError: AppError?
    @Published var errorHistory: [ErrorLogEntry] = []
    
    private let maxErrorHistory = 100
    private let securityLogger = SecurityLogger.shared
    
    private init() {
        setupErrorMonitoring()
    }
    
    //  Error Handling
    func handleError(_ error: AppError) {
        // Логируем ошибку безопасно
        securityLogger.logError(error)
        
        // Добавляем в историю
        let logEntry = ErrorLogEntry(
            error: error,
            timestamp: Date(),
            context: getCurrentContext()
        )
        addToHistory(logEntry)
        
        // Устанавливаем текущую ошибку
        currentError = error
        
        // Автоматически очищаем через 5 секунд
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            self?.clearCurrentError()
        }
        
        // Отправляем уведомление
        NotificationCenter.default.post(
            name: .errorOccurred,
            object: error
        )
    }
    
    func handleError(_ error: Error, context: String = "") {
        let appError = error as? AppError ?? AppError.unknownError(error.localizedDescription)
        handleError(appError)
    }
    
    func clearCurrentError() {
        currentError = nil
    }
    
    func clearErrorHistory() {
        errorHistory.removeAll()
    }
    
    //  Error Recovery
    func retryLastOperation() {
        // Логика повторной попытки
        print("🔄 Повторная попытка последней операции")
    }
    
    //  Error Analysis
    func getErrorStatistics() -> ErrorStatistics {
        let totalErrors = errorHistory.count
        let networkErrors = errorHistory.filter { 
            if case .networkError = $0.error { return true }
            return false
        }.count
        let validationErrors = errorHistory.filter { 
            if case .validationError = $0.error { return true }
            return false
        }.count
        let dataErrors = errorHistory.filter { 
            if case .dataError = $0.error { return true }
            return false
        }.count
        
        return ErrorStatistics(
            totalErrors: totalErrors,
            networkErrors: networkErrors,
            validationErrors: validationErrors,
            dataErrors: dataErrors,
            lastErrorDate: errorHistory.last?.timestamp
        )
    }
    
    //  Private Methods
    private func setupErrorMonitoring() {
        // Мониторинг критических ошибок
        NotificationCenter.default.publisher(for: .dataServiceError)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                if let error = notification.object as? AppError {
                    self?.handleCriticalError(error)
                }
            }
            .store(in: &cancellables)
    }
    
    private func handleCriticalError(_ error: AppError) {
        // Критические ошибки требуют особого внимания
        securityLogger.logCriticalError(error)
        
        // Отправляем уведомление администратору
        NotificationCenter.default.post(
            name: .criticalErrorOccurred,
            object: error
        )
    }
    
    private func addToHistory(_ entry: ErrorLogEntry) {
        errorHistory.append(entry)
        
        // Ограничиваем размер истории
        if errorHistory.count > maxErrorHistory {
            errorHistory.removeFirst(errorHistory.count - maxErrorHistory)
        }
    }
    
    private func getCurrentContext() -> String {
        // Получаем контекст текущей операции
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "HH:mm:ss"
        return "Context: \(dateFormatter.string(from: Date()))"
    }
    
    //  Combine
    private var cancellables = Set<AnyCancellable>()
}

//  Supporting Types
struct ErrorLogEntry: Identifiable {
    let id = UUID()
    let error: AppError
    let timestamp: Date
    let context: String
    
    var formattedTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy HH:mm:ss"
        return formatter.string(from: timestamp)
    }
}

struct ErrorStatistics {
    let totalErrors: Int
    let networkErrors: Int
    let validationErrors: Int
    let dataErrors: Int
    let lastErrorDate: Date?
    
    var hasErrors: Bool {
        totalErrors > 0
    }
    
    var mostCommonErrorType: String {
        let errors = [
            ("Network", networkErrors),
            ("Validation", validationErrors),
            ("Data", dataErrors)
        ]
        
        return errors.max(by: { $0.1 < $1.1 })?.0 ?? "Unknown"
    }
}

//  Notification Names
extension Notification.Name {
    static let errorOccurred = Notification.Name("errorOccurred")
    static let criticalErrorOccurred = Notification.Name("criticalErrorOccurred")
}

//  Error View Modifier
struct ErrorAlert: ViewModifier {
    @ObservedObject var errorService: ErrorHandlingService
    
    func body(content: Content) -> some View {
        content
            .alert("Ошибка", isPresented: Binding(
                get: { errorService.currentError != nil },
                set: { isPresented in
                    if !isPresented {
                        errorService.clearCurrentError()
                    }
                }
            )) {
                Button("OK") {
                    errorService.clearCurrentError()
                }
                Button("Повторить") {
                    errorService.retryLastOperation()
                }
            } message: {
                if let error = errorService.currentError {
                    Text(error.localizedDescription)
                }
            }
    }
}

//  View Extension
extension View {
    func errorAlert() -> some View {
        modifier(ErrorAlert(errorService: ErrorHandlingService.shared))
    }
} 
