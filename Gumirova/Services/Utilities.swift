//
//  Utilities.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 01.07.2025.
//

import SwiftUI

// MARK: - DateFormatter Helper (Singleton для производительности)
class DateFormatterHelper {
    static let shared = DateFormatterHelper()
    
    private let shortFormatter: DateFormatter
    private let longFormatter: DateFormatter
    private let timeFormatter: DateFormatter
    
    private init() {
        shortFormatter = DateFormatter()
        shortFormatter.dateFormat = "dd.MM.yyyy"
        
        longFormatter = DateFormatter()
        longFormatter.dateStyle = .full
        longFormatter.timeStyle = .none
        
        timeFormatter = DateFormatter()
        timeFormatter.timeStyle = .short
        timeFormatter.dateStyle = .none
    }
    
    func format(_ date: Date) -> String {
        shortFormatter.string(from: date)
    }
    
    func formatLong(_ date: Date) -> String {
        longFormatter.string(from: date)
    }
    
    func formatTime(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }
}

// MARK: - Image Cache для производительности
class ImageCache {
    static let shared = ImageCache()
    private var cache: [String: UIImage] = [:]
    private let cacheQueue = DispatchQueue(label: "image.cache.queue", attributes: .concurrent)
    
    private init() {}
    
    func setImage(_ image: UIImage, forKey key: String) {
        cacheQueue.async(flags: .barrier) {
            self.cache[key] = image
        }
    }
    
    func getImage(forKey key: String) -> UIImage? {
        var image: UIImage?
        cacheQueue.sync {
            image = cache[key]
        }
        return image
    }
    
    func clearCache() {
        cacheQueue.async(flags: .barrier) {
            self.cache.removeAll()
        }
    }
}

// MARK: - Number Formatter Helper
class NumberFormatterHelper {
    static let shared = NumberFormatterHelper()
    
    private let currencyFormatter: NumberFormatter
    private let decimalFormatter: NumberFormatter
    
    private init() {
        currencyFormatter = NumberFormatter()
        currencyFormatter.numberStyle = .decimal
        currencyFormatter.minimumFractionDigits = 0
        currencyFormatter.maximumFractionDigits = 2
        
        decimalFormatter = NumberFormatter()
        decimalFormatter.numberStyle = .decimal
        decimalFormatter.minimumFractionDigits = 2
        decimalFormatter.maximumFractionDigits = 2
    }
    
    func formatCurrency(_ amount: Double) -> String {
        let formatted = currencyFormatter.string(from: NSNumber(value: amount)) ?? "0"
        return "\(formatted) грн"
    }
    
    func formatDecimal(_ value: Double) -> String {
        return decimalFormatter.string(from: NSNumber(value: value)) ?? "0.00"
    }
}

// MARK: - Debouncer для оптимизации поиска
class Debouncer {
    private let delay: TimeInterval
    private var workItem: DispatchWorkItem?
    
    init(delay: TimeInterval) {
        self.delay = delay
    }
    
    func debounce(_ action: @escaping () -> Void) {
        workItem?.cancel()
        workItem = DispatchWorkItem { action() }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem!)
    }
}

// MARK: - Performance Utilities
struct PerformanceHelper {
    static func measureTime<T>(_ operation: () throws -> T) rethrows -> (result: T, time: TimeInterval) {
        let startTime = CFAbsoluteTimeGetCurrent()
        let result = try operation()
        let timeElapsed = CFAbsoluteTimeGetCurrent() - startTime
        return (result, timeElapsed)
    }
    
    static func logPerformance<T>(_ label: String, operation: () throws -> T) rethrows -> T {
        let (result, time) = try measureTime(operation)
        print("⏱️ \(label): \(String(format: "%.4f", time))s")
        return result
    }
} 