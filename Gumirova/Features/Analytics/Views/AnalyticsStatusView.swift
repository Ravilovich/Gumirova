//
//  AnalyticsStatusView.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI

struct AnalyticsStatusView: View {
    @StateObject private var loadingState = LoadingStateService.shared
    @State private var isLoading = false
    @State private var lastUpdateTime: Date?
    @State private var systemStatus: SystemStatus = .unknown
    @State private var analyticsWarnings: [ValidationWarning] = []
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Статус системы
                    SystemStatusCard(status: systemStatus)
                    
                    // Предупреждения аналитики
                    if !analyticsWarnings.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Системные предупреждения")
                                .font(.headline)
                            
                            AnalyticsWarningsView(warnings: analyticsWarnings)
                        }
                        .padding(.horizontal)
                    }
                    
                    // Карточки статистики
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 16) {
                        StatusCard(
                            title: "Клиенты",
                            value: "156",
                            change: "+12",
                            isPositive: true,
                            icon: "person.2.fill"
                        )
                        
                        StatusCard(
                            title: "Записи",
                            value: "89",
                            change: "+5",
                            isPositive: true,
                            icon: "calendar.badge.plus"
                        )
                        
                        StatusCard(
                            title: "Доходы",
                            value: "45 200₽",
                            change: "+8%",
                            isPositive: true,
                            icon: "rublesign.circle.fill"
                        )
                        
                        StatusCard(
                            title: "Продукты",
                            value: "234",
                            change: "-3",
                            isPositive: false,
                            icon: "bag.fill"
                        )
                    }
                    .padding(.horizontal)
                    
                    // График активности
                    ActivityChartView()
                        .padding(.horizontal)
                    
                    // Последнее обновление
                    if let lastUpdate = lastUpdateTime {
                        Text("Последнее обновление: \(lastUpdate, format: .dateTime)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.top)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Аналитика")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Обновить") {
                        refreshData()
                    }
                    .disabled(isLoading)
                }
            }
            .refreshable {
                await refreshDataAsync()
            }
        }
        .onAppear {
            loadInitialData()
        }
    }
    
    private func loadInitialData() {
        generateMockWarnings()
        systemStatus = .operational
        lastUpdateTime = Date()
    }
    
    private func refreshData() {
        isLoading = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            generateMockWarnings()
            systemStatus = .operational
            lastUpdateTime = Date()
            isLoading = false
        }
    }
    
    private func refreshDataAsync() async {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                generateMockWarnings()
                systemStatus = .operational
                lastUpdateTime = Date()
                continuation.resume()
            }
        }
    }
    
    private func generateMockWarnings() {
        analyticsWarnings = [
            ValidationWarning(
                title: "Производительность",
                message: "Средняя скорость загрузки данных составляет 2.3 секунды",
                severity: .warning
            ),
            ValidationWarning(
                title: "Резервное копирование",
                message: "Последнее резервное копирование выполнено успешно",
                severity: .info
            )
        ]
    }
}

struct SystemStatusCard: View {
    let status: SystemStatus
    
    var body: some View {
        HStack {
            Image(systemName: status.icon)
                .font(.title2)
                .foregroundColor(status.color)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Статус системы")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text(status.displayName)
                    .font(.headline)
                    .foregroundColor(status.color)
            }
            
            Spacer()
            
            Circle()
                .fill(status.color)
                .frame(width: 12, height: 12)
        }
        .padding()
        .background(Color(UIColor.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
        .padding(.horizontal)
    }
}

struct StatusCard: View {
    let title: String
    let value: String
    let change: String
    let isPositive: Bool
    let icon: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.blue)
                
                Spacer()
                
                HStack(spacing: 4) {
                    Image(systemName: isPositive ? "arrow.up" : "arrow.down")
                        .font(.caption)
                    Text(change)
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .foregroundColor(isPositive ? .green : .red)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(UIColor.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
}

struct ActivityChartView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Активность за неделю")
                .font(.headline)
            
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(0..<7) { index in
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.blue.opacity(0.8))
                            .frame(width: 30, height: CGFloat.random(in: 40...120))
                        
                        Text(dayName(for: index))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.vertical)
        }
        .padding()
        .background(Color(UIColor.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
    
    private func dayName(for index: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "E"
        let date = Calendar.current.date(byAdding: .day, value: index - 6, to: Date()) ?? Date()
        return formatter.string(from: date)
    }
}

enum SystemStatus {
    case operational
    case warning
    case critical
    case unknown
    
    var displayName: String {
        switch self {
        case .operational: return "Работает нормально"
        case .warning: return "Есть предупреждения"
        case .critical: return "Критические ошибки"
        case .unknown: return "Статус неизвестен"
        }
    }
    
    var color: Color {
        switch self {
        case .operational: return .green
        case .warning: return .orange
        case .critical: return .red
        case .unknown: return .gray
        }
    }
    
    var icon: String {
        switch self {
        case .operational: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .critical: return "xmark.circle.fill"
        case .unknown: return "questionmark.circle.fill"
        }
    }
}

#Preview {
    AnalyticsStatusView()
} 