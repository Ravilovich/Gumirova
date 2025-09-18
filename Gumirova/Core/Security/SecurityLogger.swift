import Foundation
import os.log

// Импортируем AppError из BaseViewModel
import SwiftUI

// MARK: - Security Logger
class SecurityLogger {
    static let shared = SecurityLogger()
    
    private let logger = Logger(subsystem: "com.gumirova.app", category: "security")
    private let sensitivePatterns: [String] = [
        "password",
        "token",
        "key",
        "secret",
        "auth",
        "credential",
        "phone",
        "email",
        "address"
    ]
    
    private init() {}
    
    // MARK: - Public Logging Methods
    func logInfo(_ message: String, context: [String: Any]? = nil) {
        let sanitizedMessage = sanitizeMessage(message)
        let sanitizedContext = sanitizeContext(context)
        
        logger.info("ℹ️ \(sanitizedMessage, privacy: .public)")
        
        if let context = sanitizedContext {
            logger.info("📋 Context: \(context, privacy: .public)")
        }
    }
    
    func logWarning(_ message: String, context: [String: Any]? = nil) {
        let sanitizedMessage = sanitizeMessage(message)
        let sanitizedContext = sanitizeContext(context)
        
        logger.warning("⚠️ \(sanitizedMessage, privacy: .public)")
        
        if let context = sanitizedContext {
            logger.warning("📋 Context: \(context, privacy: .public)")
        }
    }
    
    func logError(_ error: Error, context: [String: Any]? = nil) {
        let sanitizedMessage = sanitizeMessage(error.localizedDescription)
        let sanitizedContext = sanitizeContext(context)
        
        logger.error("❌ Error: \(sanitizedMessage, privacy: .public)")
        
        if let context = sanitizedContext {
            logger.error("📋 Context: \(context, privacy: .public)")
        }
        
        // Логируем стек вызовов только в debug режиме
        #if DEBUG
        logger.error("🔍 Stack trace: \(Thread.callStackSymbols.joined(separator: "\n"), privacy: .public)")
        #endif
    }
    
    func logCriticalError(_ error: Error, context: [String: Any]? = nil) {
        let sanitizedMessage = sanitizeMessage(error.localizedDescription)
        let sanitizedContext = sanitizeContext(context)
        
        logger.critical("🚨 CRITICAL ERROR: \(sanitizedMessage, privacy: .public)")
        
        if let context = sanitizedContext {
            logger.critical("📋 Context: \(context, privacy: .public)")
        }
        
        // Отправляем критическую ошибку в систему мониторинга
        sendCriticalErrorToMonitoring(error, context: sanitizedContext)
    }
    
    func logAppError(_ error: AppError, context: [String: Any]? = nil) {
        let sanitizedMessage = sanitizeMessage(error.localizedDescription)
        let sanitizedContext = sanitizeContext(context)
        
        logger.error("❌ App Error: \(sanitizedMessage, privacy: .public)")
        
        if let context = sanitizedContext {
            logger.error("📋 Context: \(context, privacy: .public)")
        }
    }
    
    func logUserAction(_ action: String, userId: String? = nil, context: [String: Any]? = nil) {
        let sanitizedAction = sanitizeMessage(action)
        let sanitizedContext = sanitizeContext(context)
        
        var logMessage = "👤 User Action: \(sanitizedAction)"
        if let userId = userId {
            logMessage += " (User: \(maskUserId(userId)))"
        }
        
        logger.info("\(logMessage, privacy: .public)")
        
        if let context = sanitizedContext {
            logger.info("📋 Context: \(context, privacy: .public)")
        }
    }
    
    func logDataAccess(_ dataType: String, operation: String, userId: String? = nil, context: [String: Any]? = nil) {
        let sanitizedDataType = sanitizeMessage(dataType)
        let sanitizedOperation = sanitizeMessage(operation)
        let sanitizedContext = sanitizeContext(context)
        
        var logMessage = "📊 Data Access: \(sanitizedOperation) on \(sanitizedDataType)"
        if let userId = userId {
            logMessage += " (User: \(maskUserId(userId)))"
        }
        
        logger.info("\(logMessage, privacy: .public)")
        
        if let context = sanitizedContext {
            logger.info("📋 Context: \(context, privacy: .public)")
        }
    }
    
    func logSecurityEvent(_ event: String, severity: SecurityEventSeverity, context: [String: Any]? = nil) {
        let sanitizedEvent = sanitizeMessage(event)
        let sanitizedContext = sanitizeContext(context)
        
        let severityIcon = severity.icon
        let severityText = severity.rawValue.uppercased()
        
        logger.warning("🛡️ \(severityIcon) SECURITY EVENT (\(severityText)): \(sanitizedEvent, privacy: .public)")
        
        if let context = sanitizedContext {
            logger.warning("📋 Context: \(context, privacy: .public)")
        }
        
        // Отправляем события безопасности в систему мониторинга
        sendSecurityEventToMonitoring(event, severity: severity, context: sanitizedContext)
    }
    
    // MARK: - Private Methods
    private func sanitizeMessage(_ message: String) -> String {
        var sanitized = message
        
        // Удаляем чувствительные данные
        for pattern in sensitivePatterns {
            let regex = try? NSRegularExpression(pattern: "\(pattern)[\\s]*[:=]\\s*[^\\s]+", options: .caseInsensitive)
            sanitized = regex?.stringByReplacingMatches(in: sanitized, options: [], range: NSRange(sanitized.startIndex..., in: sanitized), withTemplate: "\(pattern): [REDACTED]") ?? sanitized
        }
        
        // Удаляем номера телефонов
        let phoneRegex = try? NSRegularExpression(pattern: "\\+?[0-9]{10,}", options: [])
        sanitized = phoneRegex?.stringByReplacingMatches(in: sanitized, options: [], range: NSRange(sanitized.startIndex..., in: sanitized), withTemplate: "[PHONE_REDACTED]") ?? sanitized
        
        // Удаляем email адреса
        let emailRegex = try? NSRegularExpression(pattern: "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}", options: [])
        sanitized = emailRegex?.stringByReplacingMatches(in: sanitized, options: [], range: NSRange(sanitized.startIndex..., in: sanitized), withTemplate: "[EMAIL_REDACTED]") ?? sanitized
        
        return sanitized
    }
    
    private func sanitizeContext(_ context: [String: Any]?) -> [String: Any]? {
        guard let context = context else { return nil }
        
        var sanitized: [String: Any] = [:]
        
        for (key, value) in context {
            let sanitizedKey = sanitizeMessage(key)
            let sanitizedValue: Any
            
            if let stringValue = value as? String {
                sanitizedValue = sanitizeMessage(stringValue)
            } else if let dictValue = value as? [String: Any] {
                sanitizedValue = sanitizeContext(dictValue) ?? [:]
            } else {
                sanitizedValue = value
            }
            
            sanitized[sanitizedKey] = sanitizedValue
        }
        
        return sanitized
    }
    
    private func maskUserId(_ userId: String) -> String {
        if userId.count <= 4 {
            return String(repeating: "*", count: userId.count)
        } else {
            let prefix = String(userId.prefix(2))
            let suffix = String(userId.suffix(2))
            return "\(prefix)***\(suffix)"
        }
    }
    
    private func sendCriticalErrorToMonitoring(_ error: Error, context: [String: Any]?) {
        // В реальном приложении здесь будет отправка в систему мониторинга
        // Например, Crashlytics, Sentry, или собственная система
        #if DEBUG
        print("🚨 CRITICAL ERROR SENT TO MONITORING: \(error.localizedDescription)")
        #endif
    }
    
    private func sendSecurityEventToMonitoring(_ event: String, severity: SecurityEventSeverity, context: [String: Any]?) {
        // В реальном приложении здесь будет отправка в систему мониторинга безопасности
        #if DEBUG
        print("🛡️ SECURITY EVENT SENT TO MONITORING: \(event) (\(severity.rawValue))")
        #endif
    }
}

// MARK: - Security Event Severity
enum SecurityEventSeverity: String, CaseIterable {
    case low = "low"
    case medium = "medium"
    case high = "high"
    case critical = "critical"
    
    var icon: String {
        switch self {
        case .low: return "🔵"
        case .medium: return "🟡"
        case .high: return "🟠"
        case .critical: return "🔴"
        }
    }
}

// MARK: - Logging Extensions
extension SecurityLogger {
    func logPerformance(_ operation: String, duration: TimeInterval, context: [String: Any]? = nil) {
        let sanitizedOperation = sanitizeMessage(operation)
        let sanitizedContext = sanitizeContext(context)
        
        logger.info("⏱️ Performance: \(sanitizedOperation, privacy: .public) took \(String(format: "%.4f", duration), privacy: .public)s")
        
        if let context = sanitizedContext {
            logger.info("📋 Context: \(context, privacy: .public)")
        }
    }
    
    func logMemoryUsage(_ operation: String, memoryUsage: Int, context: [String: Any]? = nil) {
        let sanitizedOperation = sanitizeMessage(operation)
        let sanitizedContext = sanitizeContext(context)
        let memoryMB = Double(memoryUsage) / 1024.0 / 1024.0
        
        logger.info("💾 Memory: \(sanitizedOperation, privacy: .public) used \(String(format: "%.2f", memoryMB), privacy: .public) MB")
        
        if let context = sanitizedContext {
            logger.info("📋 Context: \(context, privacy: .public)")
        }
    }
    
    func logNetworkRequest(_ url: String, method: String, statusCode: Int? = nil, context: [String: Any]? = nil) {
        let sanitizedUrl = sanitizeMessage(url)
        let sanitizedContext = sanitizeContext(context)
        
        var logMessage = "🌐 Network: \(method) \(sanitizedUrl)"
        if let statusCode = statusCode {
            logMessage += " (\(statusCode))"
        }
        
        logger.info("\(logMessage, privacy: .public)")
        
        if let context = sanitizedContext {
            logger.info("📋 Context: \(context, privacy: .public)")
        }
    }
}

// MARK: - Convenience Methods
extension SecurityLogger {
    static func info(_ message: String, context: [String: Any]? = nil) {
        shared.logInfo(message, context: context)
    }
    
    static func warning(_ message: String, context: [String: Any]? = nil) {
        shared.logWarning(message, context: context)
    }
    
    static func error(_ error: Error, context: [String: Any]? = nil) {
        shared.logError(error, context: context)
    }
    
    static func critical(_ error: Error, context: [String: Any]? = nil) {
        shared.logCriticalError(error, context: context)
    }
    
    static func appError(_ error: AppError, context: [String: Any]? = nil) {
        shared.logAppError(error, context: context)
    }
    
    static func userAction(_ action: String, userId: String? = nil, context: [String: Any]? = nil) {
        shared.logUserAction(action, userId: userId, context: context)
    }
    
    static func dataAccess(_ dataType: String, operation: String, userId: String? = nil, context: [String: Any]? = nil) {
        shared.logDataAccess(dataType, operation: operation, userId: userId, context: context)
    }
    
    static func securityEvent(_ event: String, severity: SecurityEventSeverity, context: [String: Any]? = nil) {
        shared.logSecurityEvent(event, severity: severity, context: context)
    }
} 