import SwiftUI
import Combine

//  Loading State
enum LoadingState: Equatable {
    case idle
    case loading
    case success
    case error(String)
    
    var isLoading: Bool {
        self == .loading
    }

    var isError: Bool {
        if case .error = self {
            return true
        }
        return false
    }
    
    var errorMessage: String? {
        if case .error(let message) = self {
            return message
        }
        return nil
    }
}

//  App Error
enum AppError: LocalizedError, Equatable {
    case networkError(String)
    case validationError(String)
    case dataError(String)
    case permissionError(String)
    case unknownError(String)
    
    var errorDescription: String? {
        switch self {
        case .networkError(let message):
            return "Ошибка сети: \(message)"
        case .validationError(let message):
            return "Ошибка валидации: \(message)"
        case .dataError(let message):
            return "Ошибка данных: \(message)"
        case .permissionError(let message):
            return "Ошибка разрешений: \(message)"
        case .unknownError(let message):
            return "Неизвестная ошибка: \(message)"
        }
    }
}

//  Base ViewModel
@MainActor
class BaseViewModel: ObservableObject {
    @Published var loadingState: LoadingState = .idle
    @Published var isRefreshing = false
    
    // Performance optimizations
    var cancellables = Set<AnyCancellable>()
    private var debouncers: [String: Debouncer] = [:]
    
    // Error handling
    private let errorService = ErrorHandlingService.shared
    
    init() {
        setupErrorHandling()
    }
    
    //  Error Handling
    private func setupErrorHandling() {
        // Подписываемся на глобальные ошибки
        NotificationCenter.default.publisher(for: .dataServiceError)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                if let error = notification.object as? AppError {
                    self?.handleError(error)
                }
            }
            .store(in: &cancellables)
    }
    
    func handleError(_ error: AppError) {
        loadingState = .error(error.localizedDescription)
        errorService.handleError(error)
    }
    
    //  Loading State Management
    func withLoading<T>(_ message: String, operation: @escaping () async throws -> T) async -> T? {
        loadingState = .loading
        
        do {
            let result = try await operation()
            loadingState = .success
            return result
        } catch {
            let appError = error as? AppError ?? AppError.unknownError(error.localizedDescription)
            handleError(appError)
            return nil
        }
    }
    
    func withRefreshing<T>(operation: @escaping () async throws -> T) async -> T? {
        guard !isRefreshing else { return nil }
        
        isRefreshing = true
        defer { isRefreshing = false }
        
        do {
            let result = try await operation()
            return result
        } catch {
            let appError = error as? AppError ?? AppError.unknownError(error.localizedDescription)
            handleError(appError)
            return nil
        }
    }
    
    //  Debouncing
    func debounce(id: String, delay: TimeInterval = 0.5, action: @escaping () -> Void) {
        if debouncers[id] == nil {
            debouncers[id] = Debouncer(delay: delay)
        }
        debouncers[id]?.debounce(action)
    }
    
    //  Performance
    open func performRefresh() async throws {
        // Override in subclasses
        throw AppError.unknownError("Refresh not implemented")
    }
    
    //  Cleanup
    func cleanup() {
        cancellables.removeAll()
        debouncers.removeAll()
    }
    
    deinit {
        Task { @MainActor in
            cleanup()
        }
    }
}

//  ViewModel Protocols
protocol Refreshable {
    func refresh() async
}

protocol Searchable {
    var searchText: String { get set }
    var filteredItems: [Any] { get }
}

protocol Paginatable {
    var hasMorePages: Bool { get }
    func loadNextPage() async
}

//  Performance Extensions
extension BaseViewModel {
    func measurePerformance<T>(_ label: String, operation: () throws -> T) rethrows -> T {
        let (result, time) = try PerformanceHelper.measureTime(operation)
        print("⏱️ \(label): \(String(format: "%.4f", time))s")
        return result
    }
    
    func logMemoryUsage(_ label: String) {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size)/4
        
        let kerr: kern_return_t = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_,
                         task_flavor_t(MACH_TASK_BASIC_INFO),
                         $0,
                         &count)
            }
        }
        
        if kerr == KERN_SUCCESS {
            let usedMB = Double(info.resident_size) / 1024.0 / 1024.0
            print("💾 \(label): \(String(format: "%.2f", usedMB)) MB")
        }
    }
}
