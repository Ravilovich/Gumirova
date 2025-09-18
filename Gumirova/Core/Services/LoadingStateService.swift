//
//  LoadingStateService.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 01.07.2025.
//

import SwiftUI
import Combine

// MARK: - Loading State Types
enum LoadingStateType: String, CaseIterable {
    case idle = "idle"
    case loading = "loading"
    case success = "success"
    case error = "error"
    case empty = "empty"
    case refreshing = "refreshing"
    
    var displayName: String {
        switch self {
        case .idle: return "Ожидание"
        case .loading: return "Загрузка"
        case .success: return "Успешно"
        case .error: return "Ошибка"
        case .empty: return "Пусто"
        case .refreshing: return "Обновление"
        }
    }
    
    var icon: String {
        switch self {
        case .idle: return "clock"
        case .loading: return "arrow.clockwise"
        case .success: return "checkmark.circle"
        case .error: return "exclamationmark.triangle"
        case .empty: return "tray"
        case .refreshing: return "arrow.clockwise.circle"
        }
    }
    
    var color: Color {
        switch self {
        case .idle: return .gray
        case .loading: return .blue
        case .success: return .green
        case .error: return .red
        case .empty: return .orange
        case .refreshing: return .blue
        }
    }
}

// MARK: - Loading State Model
struct ServiceLoadingState {
    let type: LoadingStateType
    let message: String?
    let progress: Double?
    let canRetry: Bool
    let retryAction: (() -> Void)?
    
    init(
        type: LoadingStateType,
        message: String? = nil,
        progress: Double? = nil,
        canRetry: Bool = false,
        retryAction: (() -> Void)? = nil
    ) {
        self.type = type
        self.message = message
        self.progress = progress
        self.canRetry = canRetry
        self.retryAction = retryAction
    }
    
    static let idle = ServiceLoadingState(type: .idle)
    static let loading = ServiceLoadingState(type: .loading, message: "Загрузка...")
    static let success = ServiceLoadingState(type: .success)
    static let error = ServiceLoadingState(type: .error, message: "Произошла ошибка", canRetry: true)
    static let empty = ServiceLoadingState(type: .empty, message: "Данные отсутствуют")
    static let refreshing = ServiceLoadingState(type: .refreshing, message: "Обновление...")
    
    var isLoading: Bool {
        type == .loading || type == .refreshing
    }
    
    var isError: Bool {
        type == .error
    }
    
    var isSuccess: Bool {
        type == .success
    }
    
    var isEmpty: Bool {
        type == .empty
    }
}

// MARK: - Loading State Service
@MainActor
class LoadingStateService: ObservableObject {
    static let shared = LoadingStateService()
    
    @Published var currentState: ServiceLoadingState = .idle
    @Published var isLoading: Bool = false
    @Published var loadingMessage: String?
    @Published var loadingProgress: Double?
    
    private var loadingStates: [String: ServiceLoadingState] = [:]
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        setupStateMonitoring()
    }
    
    // MARK: - State Management
    private func setupStateMonitoring() {
        $currentState
            .sink { [weak self] state in
                self?.isLoading = state.isLoading
                self?.loadingMessage = state.message
                self?.loadingProgress = state.progress
            }
            .store(in: &cancellables)
    }
    
    func setState(_ state: ServiceLoadingState, for key: String? = nil) {
        if let key = key {
            loadingStates[key] = state
        }
        currentState = state
    }
    
    func setLoading(_ message: String? = nil, progress: Double? = nil) {
        setState(ServiceLoadingState(type: .loading, message: message, progress: progress))
    }
    
    func setSuccess(_ message: String? = nil) {
        setState(ServiceLoadingState(type: .success, message: message))
    }
    
    func setError(_ message: String? = nil, canRetry: Bool = true, retryAction: (() -> Void)? = nil) {
        setState(ServiceLoadingState(
            type: .error,
            message: message ?? "Произошла ошибка",
            canRetry: canRetry,
            retryAction: retryAction
        ))
    }
    
    func setEmpty(_ message: String? = nil) {
        setState(ServiceLoadingState(type: .empty, message: message ?? "Данные отсутствуют"))
    }
    
    func setRefreshing(_ message: String? = nil) {
        setState(ServiceLoadingState(type: .refreshing, message: message ?? "Обновление..."))
    }
    
    func setIdle() {
        setState(.idle)
    }
    
    // MARK: - Async Operations
    func withLoading<T>(_ message: String? = nil, operation: @escaping () async throws -> T) async -> T? {
        setLoading(message)
        
        do {
            let result = try await operation()
            setSuccess()
            return result
        } catch {
            setError(error.localizedDescription)
            return nil
        }
    }
    
    func withProgress<T>(_ message: String? = nil, operation: @escaping (Double) async throws -> T) async -> T? {
        setLoading(message, progress: 0.0)
        
        do {
            let result = try await operation(1.0)
            setSuccess()
            return result
        } catch {
            setError(error.localizedDescription)
            return nil
        }
    }
    
    // MARK: - State Retrieval
    func getState(for key: String) -> ServiceLoadingState? {
        return loadingStates[key]
    }
    
    func clearState(for key: String) {
        loadingStates.removeValue(forKey: key)
    }
    
    func clearAllStates() {
        loadingStates.removeAll()
        setIdle()
    }
}

// MARK: - Loading State View Components
// Удалено - теперь используются отдельные файлы LoadingStateView.swift и EmptyStateView.swift

// MARK: - Loading State Modifiers
struct LoadingStateModifier: ViewModifier {
    @ObservedObject var loadingService: LoadingStateService
    let onRetry: (() -> Void)?
    
    init(loadingService: LoadingStateService = .shared, onRetry: (() -> Void)? = nil) {
        self.loadingService = loadingService
        self.onRetry = onRetry
    }
    
    func body(content: Content) -> some View {
        LoadingStateView(
            state: convertToLoadingState(loadingService.currentState),
            onRetry: onRetry,
            content: { content }
        )
    }
    
    private func convertToLoadingState(_ serviceState: ServiceLoadingState) -> LoadingState {
        switch serviceState.type {
        case .idle:
            return .idle
        case .loading, .refreshing:
            return .loading
        case .success:
            return .success
        case .error:
            return .error(serviceState.message ?? "Произошла ошибка")
        case .empty:
            return .idle
        }
    }
}

// MARK: - View Extensions
extension View {
    func loadingState(
        service: LoadingStateService = .shared,
        onRetry: (() -> Void)? = nil
    ) -> some View {
        modifier(LoadingStateModifier(loadingService: service, onRetry: onRetry))
    }
    
    func loadingOverlay(
        isLoading: Bool,
        message: String? = nil
    ) -> some View {
        self.overlay(
            ZStack {
                if isLoading {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                    
                    VStack(spacing: 12) {
                        SwiftUI.ProgressView()
                            .scaleEffect(1.2)
                        
                        if let message = message {
                            Text(message)
                                .font(.caption)
                                .foregroundColor(.white)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }
            }
        )
    }
}

// MARK: - Loading State Publishers
extension LoadingStateService {
    
    func loadingPublisher<T>(_ operation: @escaping () async throws -> T) -> AnyPublisher<T, Error> {
        return Future { [weak self] promise in
            Task {
                self?.setLoading()
                
                do {
                    let result = try await operation()
                    await MainActor.run {
                        self?.setSuccess()
                    }
                    promise(.success(result))
                } catch {
                    await MainActor.run {
                        self?.setError(error.localizedDescription)
                    }
                    promise(.failure(error))
                }
            }
        }
        .eraseToAnyPublisher()
    }
    
    func progressPublisher<T>(
        _ operation: @escaping (Double) async throws -> T
    ) -> AnyPublisher<T, Error> {
        return Future { [weak self] promise in
            Task {
                await MainActor.run {
                    self?.setLoading(progress: 0.0)
                }
                
                do {
                    let result = try await operation(1.0)
                    await MainActor.run {
                        self?.setSuccess()
                    }
                    promise(.success(result))
                } catch {
                    await MainActor.run {
                        self?.setError(error.localizedDescription)
                    }
                    promise(.failure(error))
                }
            }
        }
        .eraseToAnyPublisher()
    }
}

// MARK: - Loading State Helpers
extension LoadingStateService {
    
    // MARK: - Batch Operations
    func withBatchLoading<T>(
        items: [T],
        message: String? = nil,
        operation: @escaping (T) async throws -> Void
    ) async {
        setLoading(message ?? "Обработка...", progress: 0.0)
        
        for (index, item) in items.enumerated() {
            let progress = Double(index) / Double(items.count)
            setLoading(message ?? "Обработка...", progress: progress)
            
            do {
                try await operation(item)
            } catch {
                setError("Ошибка при обработке элемента \(index + 1): \(error.localizedDescription)")
                return
            }
        }
        
        setSuccess("Обработка завершена")
    }
    
    // MARK: - Timeout Handling
    func withTimeout<T>(
        _ timeout: TimeInterval,
        message: String? = nil,
        operation: @escaping () async throws -> T
    ) async -> T? {
        setLoading(message)
        
        return await withTaskGroup(of: T?.self) { group in
            group.addTask {
                do {
                    return try await operation()
                } catch {
                    return nil
                }
            }
            
            group.addTask {
                try? await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                return nil
            }
            
            let result = await group.next()
            group.cancelAll()
            
            if let result = result {
                setSuccess()
                return result
            } else {
                setError("Операция превысила время ожидания")
                return nil
            }
        }
    }
} 