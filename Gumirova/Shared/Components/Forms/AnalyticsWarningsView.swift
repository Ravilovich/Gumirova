//
//  AnalyticsWarningsView.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI

// Локальные типы для замены AnalyticsValidationService
struct ValidationWarning {
    let title: String
    let message: String
    let severity: ValidationSeverity
}

enum ValidationSeverity {
    case info
    case warning
    case critical
    
    var color: Color {
        switch self {
        case .info: return .blue
        case .warning: return .orange
        case .critical: return .red
        }
    }
    
    var icon: String {
        switch self {
        case .info: return "info.circle"
        case .warning: return "exclamationmark.triangle"
        case .critical: return "xmark.circle"
        }
    }
}

struct AnalyticsWarningsView: View {
    let warnings: [ValidationWarning]
    
    var criticalWarnings: [ValidationWarning] {
        warnings.filter { $0.severity == .critical }
    }
    
    var warningMessages: [ValidationWarning] {
        warnings.filter { $0.severity == .warning }
    }
    
    var infoMessages: [ValidationWarning] {
        warnings.filter { $0.severity == .info }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !warnings.isEmpty {
                // Критические предупреждения
                if !criticalWarnings.isEmpty {
                    WarningSection(
                        title: "Критические проблемы",
                        warnings: criticalWarnings,
                        color: .red
                    )
                }
                
                // Предупреждения
                if !warningMessages.isEmpty {
                    WarningSection(
                        title: "Предупреждения",
                        warnings: warningMessages,
                        color: .orange
                    )
                }
                
                // Информационные сообщения
                if !infoMessages.isEmpty {
                    WarningSection(
                        title: "Информация",
                        warnings: infoMessages,
                        color: .blue
                    )
                }
            } else {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Проблем не обнаружено")
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
            }
        }
    }
}

struct WarningSection: View {
    let title: String
    let warnings: [ValidationWarning]
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: warnings.first?.severity.icon ?? "info.circle")
                    .foregroundColor(color)
                Text(title)
                    .font(.headline)
                    .foregroundColor(color)
            }
            
            ForEach(warnings.indices, id: \.self) { index in
                WarningRow(warning: warnings[index])
            }
        }
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(color.opacity(0.3), lineWidth: 1)
        )
    }
}

struct WarningRow: View {
    let warning: ValidationWarning
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(warning.title)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Text(warning.message)
                .font(.caption)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Preview

#Preview {
    AnalyticsWarningsView(warnings: previewWarnings)
        .padding()
}

private let previewWarnings: [ValidationWarning] = [
    ValidationWarning(
        title: "Критическая ошибка безопасности",
        message: "Обнаружена потенциальная уязвимость в системе аутентификации",
        severity: .critical
    ),
    ValidationWarning(
        title: "Предупреждение о производительности",
        message: "Обнаружены медленные запросы к базе данных",
        severity: .warning
    ),
    ValidationWarning(
        title: "Информация о системе",
        message: "Все компоненты работают в штатном режиме",
        severity: .info
    )
] 