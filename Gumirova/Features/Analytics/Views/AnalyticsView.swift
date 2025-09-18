//
//  AnalyticsView.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI
import Charts

enum AnalyticsSection: String, CaseIterable, Identifiable {
    case analytics = "Аналітика"
    case clients = "Клієнти" 
    case products = "Товари"
    case services = "Послуги"
    var id: String { rawValue }
}

// MARK: - MAIN ANALYTICS VIEW
struct AnalyticsView: View {
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var appointmentsViewModel: AppointmentsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var selectedPeriod: AnalyticsPeriod = .month
    @State private var selectedSection: AnalyticsSection = .analytics
    @State private var refreshTrigger = 0 // Для принудительного обновления
    
    private var sectionGradient: LinearGradient {
        AppTheme.Colors.primaryGradient
    }
    
    private var periodGradient: LinearGradient {
        LinearGradient(colors: [AppTheme.Colors.warning, AppTheme.Colors.error], startPoint: .leading, endPoint: .trailing)
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Стильный переключатель типов аналитики
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(AnalyticsSection.allCases, id: \.self) { section in
                            Button(action: {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                    selectedSection = section
                                }
                            }) {
                                Text(section.rawValue)
                                    .font(.system(size: 14, weight: .semibold))
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 25)
                                            .fill(selectedSection == section ? AnyShapeStyle(sectionGradient) : AnyShapeStyle(Color(.systemGray6)))
                                            .shadow(color: selectedSection == section ? .blue.opacity(0.3) : .clear, radius: 6, x: 0, y: 3)
                                    )
                                    .foregroundColor(selectedSection == section ? .white : AppTheme.Colors.secondaryText)
                                    .scaleEffect(selectedSection == section ? 1.05 : 1.0)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.vertical, 8)
                
                // Стильный переключатель периодов (только для финансовой аналитики)
                if selectedSection == .analytics {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(AnalyticsPeriod.allCases, id: \.self) { period in
                                Button(action: {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                        selectedPeriod = period
                                    }
                                }) {
                                    Text(period.displayName)
                                        .font(.system(size: 13, weight: .medium))
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                        .background(
                                            RoundedRectangle(cornerRadius: 20)
                                                .fill(selectedPeriod == period ? AnyShapeStyle(periodGradient) : AnyShapeStyle(Color(.systemGray5)))
                                                .shadow(color: selectedPeriod == period ? .orange.opacity(0.3) : .clear, radius: 4, x: 0, y: 2)
                                        )
                                    .foregroundColor(selectedPeriod == period ? .white : AppTheme.Colors.secondaryText)
                                        .scaleEffect(selectedPeriod == period ? 1.03 : 1.0)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .padding(.bottom, 8)
                }
                
                // Контент в зависимости от выбранного раздела
                Group {
                    switch selectedSection {
                    case .analytics:
                        FinancialAnalyticsTabView(selectedPeriod: selectedPeriod)
                            .environmentObject(clientsViewModel)
                            .environmentObject(appointmentsViewModel)
                            .environmentObject(adminViewModel)
                    case .clients:
                        ClientAnalyticsView()
                            .environmentObject(clientsViewModel)
                            .environmentObject(appointmentsViewModel)
                            .environmentObject(adminViewModel)
                    case .products:
                        ProductAnalyticsView()
                            .environmentObject(adminViewModel)
                    case .services:
                        ServiceAnalyticsView()
                            .environmentObject(appointmentsViewModel)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: AnalyticsStatusView().environmentObject(clientsViewModel).environmentObject(appointmentsViewModel).environmentObject(adminViewModel)) {
                        Image(systemName: "checkmark.shield.fill")
                            .font(.system(size: 18))
                            .foregroundColor(AppTheme.Colors.success)
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .appointmentsDataChanged)) { _ in
                print("🔄 AnalyticsView: Получено уведомление об изменении записей")
                refreshTrigger += 1
            }
            .onReceive(NotificationCenter.default.publisher(for: .clientsDataChanged)) { _ in
                print("🔄 AnalyticsView: Получено уведомление об изменении клиентов")
                refreshTrigger += 1
            }
            .onReceive(NotificationCenter.default.publisher(for: .stockDataChanged)) { _ in
                print("🔄 AnalyticsView: Получено уведомление об изменении склада")
                refreshTrigger += 1
            }
        }
        .id(refreshTrigger) // Принудительное обновление при изменении refreshTrigger
    }
}

// MARK: - FINANCIAL ANALYTICS TAB VIEW
struct FinancialAnalyticsTabView: View {
    let selectedPeriod: AnalyticsPeriod
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var appointmentsViewModel: AppointmentsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var selectedTab: FinancialTab = .overview
    
    private var financialGradient: LinearGradient {
        AppTheme.Colors.primaryGradient
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Вкладки финансовой аналитики
            TabView(selection: $selectedTab) {
                FinancialOverviewView(period: selectedPeriod)
                    .environmentObject(clientsViewModel)
                    .environmentObject(appointmentsViewModel)
                    .environmentObject(adminViewModel)
                    .tag(FinancialTab.overview)
                
                RevenueAnalysisView(period: selectedPeriod)
                    .environmentObject(clientsViewModel)
                    .environmentObject(appointmentsViewModel)
                    .environmentObject(adminViewModel)
                    .tag(FinancialTab.revenue)
                
                ProfitabilityView(period: selectedPeriod)
                    .environmentObject(clientsViewModel)
                    .environmentObject(appointmentsViewModel)
                    .environmentObject(adminViewModel)
                    .tag(FinancialTab.profitability)
                
                ForecastView(period: selectedPeriod)
                    .environmentObject(clientsViewModel)
                    .environmentObject(appointmentsViewModel)
                    .environmentObject(adminViewModel)
                    .tag(FinancialTab.forecast)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            
            // Стильный таб бар
            HStack(spacing: 0) {
                ForEach(FinancialTab.allCases, id: \.self) { tab in
                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedTab = tab
                        }
                    }) {
                        VStack(spacing: 6) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 18, weight: .medium))
                                .foregroundColor(selectedTab == tab ? .white : AppTheme.Colors.secondaryText)
                            
                            Text(tab.title)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(selectedTab == tab ? .white : AppTheme.Colors.secondaryText)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(selectedTab == tab ? AnyShapeStyle(financialGradient) : AnyShapeStyle(Color.clear))
                        )
                        .scaleEffect(selectedTab == tab ? 1.05 : 1.0)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(.ultraThinMaterial)
                    .shadow(color: AppTheme.Shadow.medium, radius: 8, x: 0, y: 4)
            )
            .padding(.horizontal, 20)
            .padding(.bottom, 10)
        }
    }
}

// MARK: - CLIENT ANALYTICS VIEW
struct ClientAnalyticsView: View {
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var appointmentsViewModel: AppointmentsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var selectedClientTab: ClientAnalyticsTab = .segmentation
    @State private var refreshTrigger = 0 // Для принудительного обновления
    
    private var clientGradient: LinearGradient {
        LinearGradient(colors: [.green, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    
    private var clientAnalytics: ClientAnalytics {
        ClientAnalytics.calculate(
            clients: clientsViewModel.clients,
            appointments: appointmentsViewModel.appointments
        )
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Клиентские табы
            TabView(selection: $selectedClientTab) {
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ClientSegmentationView(analytics: clientAnalytics)
                    }
                    .padding()
                }
                .tag(ClientAnalyticsTab.segmentation)
                
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ClientLTVView(analytics: clientAnalytics)
                    }
                    .padding()
                }
                .tag(ClientAnalyticsTab.ltv)
                
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ClientRetentionView(analytics: clientAnalytics)
                    }
                    .padding()
                }
                .tag(ClientAnalyticsTab.retention)
                
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ClientChurnView(analytics: clientAnalytics)
                    }
                    .padding()
                }
                .tag(ClientAnalyticsTab.churn)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            
            // Стильный таб бар для клиентской аналитики
            HStack(spacing: 0) {
                ForEach(ClientAnalyticsTab.allCases, id: \.self) { tab in
                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedClientTab = tab
                        }
                    }) {
                        VStack(spacing: 6) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 18, weight: .medium))
                                .foregroundColor(selectedClientTab == tab ? .white : .secondary)
                            
                            Text(tab.title)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(selectedClientTab == tab ? .white : .secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(selectedClientTab == tab ? AnyShapeStyle(clientGradient) : AnyShapeStyle(Color.clear))
                        )
                        .scaleEffect(selectedClientTab == tab ? 1.05 : 1.0)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
            )
            .padding(.horizontal, 20)
            .padding(.bottom, 10)
        }
        .onReceive(NotificationCenter.default.publisher(for: .appointmentsDataChanged)) { _ in
            print("🔄 ClientAnalyticsView: Получено уведомление об изменении записей")
            refreshTrigger += 1
        }
        .onReceive(NotificationCenter.default.publisher(for: .clientsDataChanged)) { _ in
            print("🔄 ClientAnalyticsView: Получено уведомление об изменении клиентов")
            refreshTrigger += 1
        }
        .id(refreshTrigger) // Принудительное обновление при изменении refreshTrigger
    }
}

// MARK: - PLACEHOLDER VIEWS FOR OTHER ANALYTICS
struct ProductAnalyticsView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Аналітика товарів")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Тут буде аналітика препаратів:\n• Оборачиваність\n• Рентабельність\n• Залишки\n• Популярність")
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                
                Image(systemName: "chart.bar.doc.horizontal")
                    .font(.system(size: 100))
                    .foregroundColor(.gray)
            }
            .padding()
        }
    }
}

struct ServiceAnalyticsView: View {
    @EnvironmentObject var appointmentsViewModel: AppointmentsViewModel
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Операційна аналітика")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Тут буде аналітика послуг:\n• Завантаження календаря\n• Ефективність роботи\n• Час процедур\n• Популярність послуг")
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                
                Image(systemName: "clock.circle")
                    .font(.system(size: 100))
                    .foregroundColor(.gray)
            }
            .padding()
        }
    }
}

// MARK: - CLIENT ANALYTICS TAB ENUM
enum ClientAnalyticsTab: CaseIterable {
    case segmentation, ltv, retention, churn
    
    var title: String {
        switch self {
        case .segmentation: return "Сегменти"
        case .ltv: return "LTV"
        case .retention: return "Утримання"
        case .churn: return "Відтік"
        }
    }
    
    var icon: String {
        switch self {
        case .segmentation: return "person.3.fill"
        case .ltv: return "chart.line.uptrend.xyaxis"
        case .retention: return "heart.fill"
        case .churn: return "exclamationmark.triangle.fill"
        }
    }
}

// MARK: - Period Selection
enum AnalyticsPeriod: CaseIterable {
    case week, month, quarter, year
    
    var displayName: String {
        switch self {
        case .week: return "Тиждень"
        case .month: return "Місяць"
        case .quarter: return "Квартал"
        case .year: return "Рік"
        }
    }
    
    var dateRange: (start: Date, end: Date) {
        let calendar = Calendar.current
        let now = Date()
        
        switch self {
        case .week:
            let start = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
            let end = calendar.dateInterval(of: .weekOfYear, for: now)?.end ?? now
            return (start, end)
        case .month:
            let start = calendar.dateInterval(of: .month, for: now)?.start ?? now
            let end = calendar.dateInterval(of: .month, for: now)?.end ?? now
            return (start, end)
        case .quarter:
            let quarter = calendar.component(.quarter, from: now)
            let year = calendar.component(.year, from: now)
            let startMonth = (quarter - 1) * 3 + 1
            let start = calendar.date(from: DateComponents(year: year, month: startMonth, day: 1)) ?? now
            let end = calendar.date(byAdding: .month, value: 3, to: start) ?? now
            return (start, end)
        case .year:
            let start = calendar.dateInterval(of: .year, for: now)?.start ?? now
            let end = calendar.dateInterval(of: .year, for: now)?.end ?? now
            return (start, end)
        }
    }
}

// MARK: - Tab Selection
enum FinancialTab: CaseIterable {
    case overview, revenue, profitability, forecast
    
    var title: String {
        switch self {
        case .overview: return "Загальне"
        case .revenue: return "Доходи"
        case .profitability: return "Прибуток"
        case .forecast: return "Прогноз"
        }
    }
    
    var icon: String {
        switch self {
        case .overview: return "chart.pie.fill"
        case .revenue: return "chart.bar.fill"
        case .profitability: return "chart.line.uptrend.xyaxis"
        case .forecast: return "wand.and.stars"
        }
    }
}

// MARK: - 1. ФИНАНСОВЫЙ ОБЗОР
struct FinancialOverviewView: View {
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var appointmentsViewModel: AppointmentsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    let period: AnalyticsPeriod
    
    private var analytics: FinancialAnalytics {
        FinancialAnalytics.calculate(
            clients: clientsViewModel.clients,
            appointments: appointmentsViewModel.appointments,
            period: period
        )
    }
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Основные KPI
                KPICardsView(analytics: analytics)
                
                // График выручки
                RevenueChartView(analytics: analytics, period: period)
                
                // Топ процедуры
                TopProceduresView(analytics: analytics)
                
                // Сравнение с прошлым периодом
                PeriodComparisonView(analytics: analytics, period: period)
            }
            .padding()
        }
    }
}

// MARK: - KPI Cards
struct KPICardsView: View {
    let analytics: FinancialAnalytics
    
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
            KPICard(
                title: "Виручка",
                value: "\(Int(analytics.totalRevenue)) грн",
                icon: "banknote.fill",
                color: .green,
                trend: analytics.revenueTrend
            )
            
            KPICard(
                title: "Прибуток",
                value: "\(Int(analytics.totalProfit)) грн",
                icon: "chart.line.uptrend.xyaxis.circle.fill",
                color: .blue,
                trend: analytics.profitTrend
            )
            
            KPICard(
                title: "Середній чек",
                value: "\(Int(analytics.averageCheck)) грн",
                icon: "creditcard.fill",
                color: .purple,
                trend: analytics.averageCheckTrend
            )
            
            KPICard(
                title: "Маржинальність",
                value: "\(Int(analytics.totalProfitMargin))%",
                icon: "percent",
                color: .orange,
                trend: analytics.marginTrend
            )
        }
    }
}

struct KPICard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    let trend: TrendDirection
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Spacer()
                TrendIndicator(direction: trend)
            }
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct TrendIndicator: View {
    let direction: TrendDirection
    
    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: direction.icon)
                .font(.caption)
            Text(direction.percentageText)
                .font(.caption)
                .fontWeight(.medium)
        }
        .foregroundColor(direction.color)
    }
}

// MARK: - Revenue Chart
struct RevenueChartView: View {
    let analytics: FinancialAnalytics
    let period: AnalyticsPeriod
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Динаміка доходів")
                .font(.headline)
                .fontWeight(.semibold)
            
            if !analytics.dailyRevenue.isEmpty {
                Chart {
                    ForEach(analytics.dailyRevenue, id: \.date) { dayData in
                        LineMark(
                            x: .value("День", dayData.date),
                            y: .value("Виручка", dayData.revenue)
                        )
                        .foregroundStyle(.blue.gradient)
                        .lineStyle(StrokeStyle(lineWidth: 3))
                        
                        AreaMark(
                            x: .value("День", dayData.date),
                            y: .value("Виручка", dayData.revenue)
                        )
                        .foregroundStyle(.blue.opacity(0.2))
                    }
                }
                .frame(height: 200)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: period == .week ? 1 : 7)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
            } else {
                EmptyChartView(message: "Немає даних за обраний період")
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

// MARK: - Analytics Data Models
struct FinancialAnalytics {
    let totalRevenue: Double
    let totalCosts: Double
    let totalProfit: Double
    let totalProfitMargin: Double
    let averageCheck: Double
    let appointmentCount: Int
    let clientCount: Int
    
    // Trends (в сравнении с предыдущим периодом)
    let revenueTrend: TrendDirection
    let profitTrend: TrendDirection
    let averageCheckTrend: TrendDirection
    let marginTrend: TrendDirection
    
    // Данные для графиков
    let dailyRevenue: [DayRevenue]
    let topProcedures: [ProcedureAnalytics]
    let preparationAnalytics: [PreparationAnalytics]
    
    static func calculate(clients: [Client], appointments: [Appointment], period: AnalyticsPeriod) -> FinancialAnalytics {
        let dateRange = period.dateRange
        
        // Фильтруем записи по периоду
        let periodAppointments = appointments.filter { appointment in
            appointment.date >= dateRange.start && appointment.date <= dateRange.end
        }
        
        // Основные метрики
        let totalRevenue = periodAppointments.reduce(0) { $0 + $1.amount }
        let totalCosts = calculateTotalCosts(from: periodAppointments)
        let totalProfit = totalRevenue - totalCosts
        let totalProfitMargin = totalRevenue > 0 ? (totalProfit / totalRevenue) * 100 : 0
        let averageCheck = periodAppointments.count > 0 ? totalRevenue / Double(periodAppointments.count) : 0
        let appointmentCount = periodAppointments.count
        let clientCount = Set(periodAppointments.map { $0.clientName }).count
        
        // Вычисляем тренды (заглушки для демо)
        let revenueTrend = TrendDirection.up(12.5)
        let profitTrend = TrendDirection.up(8.3)
        let averageCheckTrend = TrendDirection.down(2.1)
        let marginTrend = TrendDirection.up(5.7)
        
        // Дневная выручка
        let dailyRevenue = calculateDailyRevenue(appointments: periodAppointments, dateRange: dateRange)
        
        // Топ процедуры
        let topProcedures = calculateTopProcedures(appointments: periodAppointments)
        
        // Аналитика препаратов (заглушка)
        let preparationAnalytics: [PreparationAnalytics] = []
        
        return FinancialAnalytics(
            totalRevenue: totalRevenue,
            totalCosts: totalCosts,
            totalProfit: totalProfit,
            totalProfitMargin: totalProfitMargin,
            averageCheck: averageCheck,
            appointmentCount: appointmentCount,
            clientCount: clientCount,
            revenueTrend: revenueTrend,
            profitTrend: profitTrend,
            averageCheckTrend: averageCheckTrend,
            marginTrend: marginTrend,
            dailyRevenue: dailyRevenue,
            topProcedures: topProcedures,
            preparationAnalytics: preparationAnalytics
        )
    }
    
    private static func calculateTotalCosts(from appointments: [Appointment]) -> Double {
        return appointments.reduce(0) { totalCost, appointment in
            let appointmentCost = appointment.procedures.reduce(0.0) { procCost, procedure in
                let zoneCost = procedure.selectedZones.reduce(0.0) { zoneCost, zone in
                    // TODO: Получить purchasePrice из StockItem по stockItemId
                    return zoneCost + 0.0 // Временная заглушка вместо zone.selectedPreparation?.purchasePrice
                }
                return procCost + zoneCost
            }
            return totalCost + appointmentCost
        }
    }
    
    private static func calculateDailyRevenue(appointments: [Appointment], dateRange: (start: Date, end: Date)) -> [DayRevenue] {
        let calendar = Calendar.current
        var dailyData: [Date: Double] = [:]
        
        // Инициализируем все дни периода нулями
        var currentDate = dateRange.start
        while currentDate <= dateRange.end {
            let dayStart = calendar.startOfDay(for: currentDate)
            dailyData[dayStart] = 0
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate) ?? currentDate
        }
        
        // Добавляем выручку по дням
        for appointment in appointments {
            let dayStart = calendar.startOfDay(for: appointment.date)
            dailyData[dayStart, default: 0] += appointment.amount
        }
        
        return dailyData.map { DayRevenue(date: $0.key, revenue: $0.value) }
            .sorted { $0.date < $1.date }
    }
    
    private static func calculateTopProcedures(appointments: [Appointment]) -> [ProcedureAnalytics] {
        var procedureStats: [String: (revenue: Double, count: Int, costs: Double)] = [:]
        
        for appointment in appointments {
            for procedure in appointment.procedures {
                let name = procedure.categoryName
                let revenue = procedure.totalPrice
                // TODO: Получить purchasePrice из StockItem по stockItemId
                let costs = procedure.selectedZones.reduce(0.0) { total, zone in
                    total + 0.0 // Временная заглушка вместо zone.selectedPreparation?.purchasePrice
                }
                
                if var existing = procedureStats[name] {
                    existing.revenue += revenue
                    existing.count += 1
                    existing.costs += costs
                    procedureStats[name] = existing
                } else {
                    procedureStats[name] = (revenue: revenue, count: 1, costs: costs)
                }
            }
        }
        
        return procedureStats.map { name, stats in
            ProcedureAnalytics(
                categoryName: name,
                totalRevenue: stats.revenue,
                totalCosts: stats.costs,
                totalProfit: stats.revenue - stats.costs,
                profitMargin: stats.revenue > 0 ? ((stats.revenue - stats.costs) / stats.revenue) * 100 : 0,
                procedureCount: stats.count,
                averageCheck: stats.revenue / Double(stats.count)
            )
        }.sorted { $0.totalRevenue > $1.totalRevenue }
    }
}

struct DayRevenue {
    let date: Date
    let revenue: Double
}

enum TrendDirection {
    case up(Double)
    case down(Double)
    case neutral
    
    var icon: String {
        switch self {
        case .up: return "arrow.up"
        case .down: return "arrow.down"
        case .neutral: return "minus"
        }
    }
    
    var color: Color {
        switch self {
        case .up: return .green
        case .down: return .red
        case .neutral: return .gray
        }
    }
    
    var percentageText: String {
        switch self {
        case .up(let percent): return "+\(String(format: "%.1f", percent))%"
        case .down(let percent): return "-\(String(format: "%.1f", percent))%"
        case .neutral: return "0%"
        }
    }
}

// MARK: - Top Procedures View
struct TopProceduresView: View {
    let analytics: FinancialAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Топ процедури")
                .font(.headline)
                .fontWeight(.semibold)
            
            if !analytics.topProcedures.isEmpty {
                ForEach(Array(analytics.topProcedures.prefix(5).enumerated()), id: \.offset) { index, procedure in
                    HStack {
                        Text("\(index + 1)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .frame(width: 20, height: 20)
                            .background(Color.accentColor)
                            .clipShape(Circle())
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(procedure.categoryName)
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text("\(procedure.procedureCount) процедур")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(Int(procedure.totalRevenue)) грн")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Text("\(Int(procedure.profitMargin))% маржа")
                                .font(.caption)
                                .foregroundColor(procedure.profitMargin > 50 ? .green : .orange)
                        }
                    }
                    .padding(.vertical, 4)
                }
            } else {
                Text("Немає даних за обраний період")
                    .foregroundColor(.secondary)
                    .italic()
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

// MARK: - Period Comparison View
struct PeriodComparisonView: View {
    let analytics: FinancialAnalytics
    let period: AnalyticsPeriod
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Порівняння з попереднім періодом")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                ComparisonCard(
                    title: "Виручка",
                    currentValue: analytics.totalRevenue,
                    trend: analytics.revenueTrend,
                    icon: "banknote.fill"
                )
                
                ComparisonCard(
                    title: "Прибуток",
                    currentValue: analytics.totalProfit,
                    trend: analytics.profitTrend,
                    icon: "chart.line.uptrend.xyaxis"
                )
                
                ComparisonCard(
                    title: "Клієнти",
                    currentValue: Double(analytics.clientCount),
                    trend: TrendDirection.up(15.2),
                    icon: "person.2.fill"
                )
                
                ComparisonCard(
                    title: "Записи",
                    currentValue: Double(analytics.appointmentCount),
                    trend: TrendDirection.up(8.7),
                    icon: "calendar.badge.plus"
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct ComparisonCard: View {
    let title: String
    let currentValue: Double
    let trend: TrendDirection
    let icon: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.accentColor)
                Spacer()
                TrendIndicator(direction: trend)
            }
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text("\(Int(currentValue))")
                .font(.title3)
                .fontWeight(.bold)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

// MARK: - Empty State
struct EmptyChartView: View {
    let message: String
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.line.downtrend.xyaxis")
                .font(.system(size: 48))
                .foregroundColor(.gray)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(height: 200)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 2. ДЕТАЛЬНЫЙ АНАЛИЗ ДОХОДОВ
struct RevenueAnalysisView: View {
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var appointmentsViewModel: AppointmentsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    let period: AnalyticsPeriod
    
    private var analytics: FinancialAnalytics {
        FinancialAnalytics.calculate(
            clients: clientsViewModel.clients,
            appointments: appointmentsViewModel.appointments,
            period: period
        )
    }
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Сводка доходов
                RevenueSummaryView(analytics: analytics, period: period)
                
                // Доходы по дням недели
                WeeklyRevenueView(analytics: analytics)
                
                // Сравнение доходов по процедурам
                ProcedureRevenueComparisonView(analytics: analytics)
                
                // Среднемесячная динамика
                MonthlyTrendsView(analytics: analytics, period: period)
            }
            .padding()
        }
    }
}

// MARK: - 3. АНАЛИЗ РЕНТАБЕЛЬНОСТИ  
struct ProfitabilityView: View {
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var appointmentsViewModel: AppointmentsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    let period: AnalyticsPeriod
    
    private var analytics: FinancialAnalytics {
        FinancialAnalytics.calculate(
            clients: clientsViewModel.clients,
            appointments: appointmentsViewModel.appointments,
            period: period
        )
    }
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Общая рентабельность
                ProfitabilityOverviewView(analytics: analytics)
                
                // Рентабельность по категориям
                CategoryProfitabilityView(analytics: analytics)
                
                // Анализ затрат
                CostAnalysisView(analytics: analytics)
                
                // Рекомендации по повышению прибыли
                ProfitRecommendationsView(analytics: analytics)
            }
            .padding()
        }
    }
}

// MARK: - 4. ПРОГНОЗИРОВАНИЕ
struct ForecastView: View {
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var appointmentsViewModel: AppointmentsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    let period: AnalyticsPeriod
    
    private var analytics: FinancialAnalytics {
        FinancialAnalytics.calculate(
            clients: clientsViewModel.clients,
            appointments: appointmentsViewModel.appointments,
            period: period
        )
    }
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Прогноз доходов
                RevenueForecastView(analytics: analytics, period: period)
                
                // Прогноз роста клиентской базы
                ClientGrowthForecastView(analytics: analytics)
                
                // Сезонные тренды
                SeasonalTrendsView(analytics: analytics)
                
                // Планирование целей
                GoalPlanningView(analytics: analytics)
            }
            .padding()
        }
    }
}

// MARK: - Revenue Analysis Components
struct RevenueSummaryView: View {
    let analytics: FinancialAnalytics
    let period: AnalyticsPeriod
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Сводка доходів")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                MetricCard(
                    title: "Загальна виручка",
                    value: "\(Int(analytics.totalRevenue)) грн",
                    subtitle: "За \(period.displayName.lowercased())",
                    color: .green
                )
                
                MetricCard(
                    title: "Кількість записів",
                    value: "\(analytics.appointmentCount)",
                    subtitle: "Проведено процедур",
                    color: .blue
                )
                
                MetricCard(
                    title: "Унікальних клієнтів",
                    value: "\(analytics.clientCount)",
                    subtitle: "Обслужено",
                    color: .purple
                )
                
                MetricCard(
                    title: "Доходи в день",
                    value: "\(Int(analytics.totalRevenue / max(1, getDaysInPeriod(period)))) грн",
                    subtitle: "В середньому",
                    color: .orange
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private func getDaysInPeriod(_ period: AnalyticsPeriod) -> Double {
        switch period {
        case .week: return 7
        case .month: return 30
        case .quarter: return 90
        case .year: return 365
        }
    }
}

struct WeeklyRevenueView: View {
    let analytics: FinancialAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Доходи по днях тижня")
                .font(.headline)
                .fontWeight(.semibold)
            
            let weeklyData = calculateWeeklyRevenue(analytics.dailyRevenue)
            
            if !weeklyData.isEmpty {
                Chart {
                    ForEach(weeklyData, id: \.day) { dayData in
                        BarMark(
                            x: .value("День", dayData.day),
                            y: .value("Виручка", dayData.revenue)
                        )
                        .foregroundStyle(.blue.gradient)
                        .cornerRadius(4)
                    }
                }
                .frame(height: 200)
                .chartXAxis {
                    AxisMarks { _ in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
            } else {
                EmptyChartView(message: "Недостатньо даних для аналізу")
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private func calculateWeeklyRevenue(_ dailyRevenue: [DayRevenue]) -> [WeeklyRevenue] {
        var weeklyData: [String: Double] = [:]
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        formatter.locale = Locale(identifier: "uk_UA")
        
        for dayData in dailyRevenue {
            let dayName = formatter.string(from: dayData.date)
            weeklyData[dayName, default: 0] += dayData.revenue
        }
        
        let daysOrder = ["понеділок", "вівторок", "середа", "четвер", "п'ятниця", "субота", "неділя"]
        
        return daysOrder.compactMap { day in
            if let revenue = weeklyData[day] {
                return WeeklyRevenue(day: String(day.prefix(3)).capitalized, revenue: revenue)
            }
            return nil
        }
    }
}

struct WeeklyRevenue {
    let day: String
    let revenue: Double
}

struct ProcedureRevenueComparisonView: View {
    let analytics: FinancialAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Порівняння доходів по процедурам")
                .font(.headline)
                .fontWeight(.semibold)
            
            if !analytics.topProcedures.isEmpty {
                Chart {
                    ForEach(analytics.topProcedures.prefix(8), id: \.categoryName) { procedure in
                        BarMark(
                            x: .value("Виручка", procedure.totalRevenue),
                            y: .value("Процедура", procedure.categoryName)
                        )
                        .foregroundStyle(.green.gradient)
                        .cornerRadius(4)
                    }
                }
                .frame(height: 300)
                .chartXAxis {
                    AxisMarks { _ in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
            } else {
                EmptyChartView(message: "Немає даних про процедури")
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct MonthlyTrendsView: View {
    let analytics: FinancialAnalytics
    let period: AnalyticsPeriod
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Тренди за періодами")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                TrendCard(
                    title: "Ріст виручки",
                    value: "+12.5%",
                    subtitle: "Порівняно з попереднім періодом",
                    color: .green,
                    isPositive: true
                )
                
                TrendCard(
                    title: "Ріст клієнтів",
                    value: "+8.3%",
                    subtitle: "Нових клієнтів",
                    color: .blue,
                    isPositive: true
                )
                
                TrendCard(
                    title: "Середній чек",
                    value: "-2.1%",
                    subtitle: "Зниження",
                    color: .red,
                    isPositive: false
                )
                
                TrendCard(
                    title: "Конверсія",
                    value: "+5.7%",
                    subtitle: "Покращення",
                    color: .purple,
                    isPositive: true
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

// MARK: - Profitability Components
struct ProfitabilityOverviewView: View {
    let analytics: FinancialAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Загальна рентабельність")
                .font(.headline)
                .fontWeight(.semibold)
            
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Валова прибуток")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Text("\(Int(analytics.totalProfit)) грн")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 8) {
                    Text("Маржинальність")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Text("\(Int(analytics.totalProfitMargin))%")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(analytics.totalProfitMargin > 60 ? .green : analytics.totalProfitMargin > 40 ? .orange : .red)
                }
            }
            
            // Прогресс-бар маржинальности
            SwiftUI.ProgressView(value: analytics.totalProfitMargin, total: 100)
                .progressViewStyle(LinearProgressViewStyle(tint: analytics.totalProfitMargin > 60 ? .green : .orange))
                .scaleEffect(x: 1, y: 2, anchor: .center)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct CategoryProfitabilityView: View {
    let analytics: FinancialAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Рентабельність по категоріям")
                .font(.headline)
                .fontWeight(.semibold)
            
            ForEach(analytics.topProcedures.prefix(6), id: \.categoryName) { procedure in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(procedure.categoryName)
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Text("\(procedure.procedureCount) процедур")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(Int(procedure.totalProfit)) грн")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.green)
                        Text("\(Int(procedure.profitMargin))%")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(procedure.profitMargin > 60 ? .green : procedure.profitMargin > 40 ? .orange : .red)
                    }
                }
                .padding(.vertical, 4)
                
                if procedure.categoryName != analytics.topProcedures.prefix(6).last?.categoryName {
                    Divider()
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct CostAnalysisView: View {
    let analytics: FinancialAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Аналіз витрат")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                CostCard(
                    title: "Витрати на препарати",
                    value: "\(Int(analytics.totalCosts)) грн",
                    percentage: analytics.totalRevenue > 0 ? (analytics.totalCosts / analytics.totalRevenue * 100) : 0,
                    color: .red
                )
                
                CostCard(
                    title: "Чистий прибуток",
                    value: "\(Int(analytics.totalProfit)) грн",
                    percentage: analytics.totalRevenue > 0 ? (analytics.totalProfit / analytics.totalRevenue * 100) : 0,
                    color: .green
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct ProfitRecommendationsView: View {
    let analytics: FinancialAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Рекомендації")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVStack(alignment: .leading, spacing: 8) {
                RecommendationRow(
                    icon: "arrow.up.circle.fill",
                    title: "Збільшити процедури з високою маржею",
                    subtitle: "Фокус на процедури з маржею >60%",
                    color: .green
                )
                
                RecommendationRow(
                    icon: "dollarsign.circle.fill",
                    title: "Оптимізувати витрати на препарати",
                    subtitle: "Переглянути постачальників",
                    color: .orange
                )
                
                RecommendationRow(
                    icon: "person.2.circle.fill",
                    title: "Розвивати програми лояльності",
                    subtitle: "Утримання постійних клієнтів",
                    color: .blue
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

// MARK: - Forecast Components
struct RevenueForecastView: View {
    let analytics: FinancialAnalytics
    let period: AnalyticsPeriod
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Прогноз доходів")
                .font(.headline)
                .fontWeight(.semibold)
            
            let forecastData = generateForecastData(analytics: analytics, period: period)
            
            Chart {
                ForEach(forecastData, id: \.month) { data in
                    LineMark(
                        x: .value("Місяць", data.month),
                        y: .value("Прогноз", data.forecast)
                    )
                    .foregroundStyle(.blue)
                    .lineStyle(StrokeStyle(lineWidth: 3))
                    
                    if data.isActual {
                        AreaMark(
                            x: .value("Місяць", data.month),
                            y: .value("Факт", data.actual)
                        )
                        .foregroundStyle(.green.opacity(0.3))
                    }
                }
            }
            .frame(height: 200)
            
            HStack {
                Label("Факт", systemImage: "circle.fill")
                    .foregroundColor(.green)
                    .font(.caption)
                
                Spacer()
                
                Label("Прогноз", systemImage: "circle.fill")
                    .foregroundColor(.blue)
                    .font(.caption)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private func generateForecastData(analytics: FinancialAnalytics, period: AnalyticsPeriod) -> [ForecastData] {
        // Простой прогноз на основе текущих данных с ростом 5-15%
        let currentRevenue = analytics.totalRevenue
        let growthRate = 0.08 // 8% рост
        
        return [
            ForecastData(month: "Січ", actual: currentRevenue * 0.9, forecast: currentRevenue * 0.95, isActual: true),
            ForecastData(month: "Лют", actual: currentRevenue * 0.95, forecast: currentRevenue * 1.0, isActual: true),
            ForecastData(month: "Бер", actual: currentRevenue, forecast: currentRevenue * 1.05, isActual: true),
            ForecastData(month: "Кві", actual: 0, forecast: currentRevenue * (1 + growthRate), isActual: false),
            ForecastData(month: "Тра", actual: 0, forecast: currentRevenue * (1 + growthRate * 2), isActual: false),
            ForecastData(month: "Чер", actual: 0, forecast: currentRevenue * (1 + growthRate * 3), isActual: false)
        ]
    }
}

struct ForecastData {
    let month: String
    let actual: Double
    let forecast: Double
    let isActual: Bool
}

struct ClientGrowthForecastView: View {
    let analytics: FinancialAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Прогноз росту клієнтської бази")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                ForecastCard(
                    title: "Нових клієнтів",
                    currentValue: analytics.clientCount,
                    forecastValue: Int(Double(analytics.clientCount) * 1.15),
                    period: "наступний місяць",
                    color: .blue
                )
                
                ForecastCard(
                    title: "Повторних візитів",
                    currentValue: analytics.appointmentCount,
                    forecastValue: Int(Double(analytics.appointmentCount) * 1.12),
                    period: "наступний місяць",
                    color: .green
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct SeasonalTrendsView: View {
    let analytics: FinancialAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Сезонні тренди")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 8) {
                SeasonalTrendRow(season: "Весна", trend: .up(12.0), percentage: 12, description: "Підвищений попит на омолодження")
                SeasonalTrendRow(season: "Літо", trend: .down(8.0), percentage: 8, description: "Зниження через відпустки")
                SeasonalTrendRow(season: "Осінь", trend: .up(15.0), percentage: 15, description: "Пік сезону")
                SeasonalTrendRow(season: "Зима", trend: .neutral, percentage: 0, description: "Стабільний період")
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct GoalPlanningView: View {
    let analytics: FinancialAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Планування цілей")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVStack(spacing: 12) {
                GoalCard(
                    title: "Місячна ціль доходу",
                    target: Int(analytics.totalRevenue * 1.2),
                    current: Int(analytics.totalRevenue),
                    unit: "грн"
                )
                
                GoalCard(
                    title: "Кількість клієнтів",
                    target: analytics.clientCount + 15,
                    current: analytics.clientCount,
                    unit: "клієнтів"
                )
                
                GoalCard(
                    title: "Середній чек",
                    target: Int(analytics.averageCheck * 1.1),
                    current: Int(analytics.averageCheck),
                    unit: "грн"
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

// MARK: - Helper Components
struct MetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct TrendCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    let isPositive: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: isPositive ? "arrow.up" : "arrow.down")
                    .foregroundColor(isPositive ? .green : .red)
                Text(value)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(isPositive ? .green : .red)
            }
            
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct CostCard: View {
    let title: String
    let value: String
    let percentage: Double
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Text("\(Int(percentage))% від доходу")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct RecommendationRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

struct ForecastCard: View {
    let title: String
    let currentValue: Int
    let forecastValue: Int
    let period: String
    let color: Color
    
    var growth: Double {
        guard currentValue > 0 else { return 0 }
        return Double(forecastValue - currentValue) / Double(currentValue) * 100
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Text("\(forecastValue)")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            HStack {
                Image(systemName: growth > 0 ? "arrow.up" : "arrow.down")
                    .font(.caption)
                    .foregroundColor(growth > 0 ? .green : .red)
                Text("+\(Int(growth))%")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(growth > 0 ? .green : .red)
            }
            
            Text(period)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct SeasonalTrendRow: View {
    let season: String
    let trend: TrendDirection
    let percentage: Int
    let description: String
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(season)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            HStack(spacing: 4) {
                Image(systemName: trend.icon)
                    .foregroundColor(trend.color)
                Text(percentage > 0 ? "+\(percentage)%" : "0%")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(trend.color)
            }
        }
        .padding(.vertical, 4)
    }
}

struct GoalCard: View {
    let title: String
    let target: Int
    let current: Int
    let unit: String
    
    var progress: Double {
        guard target > 0 else { return 0 }
        return min(Double(current) / Double(target), 1.0)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Spacer()
                
                Text("\(current)/\(target) \(unit)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            SwiftUI.ProgressView(value: progress)
                .progressViewStyle(LinearProgressViewStyle(tint: progress > 0.8 ? .green : progress > 0.5 ? .orange : .red))
                .scaleEffect(x: 1, y: 1.5, anchor: .center)
            
            Text("\(Int(progress * 100))% виконано")
                .font(.caption)
                .foregroundColor(progress > 0.8 ? .green : progress > 0.5 ? .orange : .red)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

#Preview {
    AnalyticsView()
        .environmentObject(ClientsViewModel())
        .environmentObject(AppointmentsViewModel())
        .environmentObject(AdminViewModel())
}

// MARK: - CLIENT ANALYTICS COMPONENTS

// Сегментация клиентов
struct ClientSegmentationView: View {
    let analytics: ClientAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Сегментація клієнтів")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                SegmentCard(
                    title: "VIP клієнти",
                    count: analytics.vipClients.count,
                    percentage: analytics.vipPercentage,
                    color: .purple,
                    icon: "crown.fill"
                )
                
                SegmentCard(
                    title: "Постійні клієнти",
                    count: analytics.regularClients.count,
                    percentage: analytics.regularPercentage,
                    color: .green,
                    icon: "person.2.fill"
                )
                
                SegmentCard(
                    title: "Нові клієнти",
                    count: analytics.newClients.count,
                    percentage: analytics.newPercentage,
                    color: .blue,
                    icon: "person.badge.plus.fill"
                )
                
                SegmentCard(
                    title: "Спляче клієнти",
                    count: analytics.dormantClients.count,
                    percentage: analytics.dormantPercentage,
                    color: .orange,
                    icon: "zzz"
                )
            }
            
            // Детальная информация по сегментам
            VStack(spacing: 12) {
                ForEach(analytics.detailedSegments, id: \.name) { segment in
                    SegmentDetailRow(segment: segment)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct SegmentCard: View {
    let title: String
    let count: Int
    let percentage: Double
    let color: Color
    let icon: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Spacer()
                Text("\(Int(percentage))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Text("\(count)")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct SegmentDetailRow: View {
    let segment: ClientSegmentDetail
    
    var body: some View {
        HStack {
            Circle()
                .fill(segment.color)
                .frame(width: 8, height: 8)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(segment.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(segment.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(segment.count) клієнтів")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text("₴\(Int(segment.avgRevenue)) сер.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// LTV Analysis
struct ClientLTVView: View {
    let analytics: ClientAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Lifetime Value (LTV)")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                LTVCard(
                    title: "Середній LTV",
                    value: "₴\(Int(analytics.averageLTV))",
                    subtitle: "На одного клієнта",
                    color: .green
                )
                
                LTVCard(
                    title: "Максимальний LTV",
                    value: "₴\(Int(analytics.maxLTV))",
                    subtitle: "Найкращий клієнт",
                    color: .purple
                )
                
                LTVCard(
                    title: "Прогноз LTV",
                    value: "₴\(Int(analytics.predictedLTV))",
                    subtitle: "На 12 місяців",
                    color: .blue
                )
                
                LTVCard(
                    title: "ROI клієнтів",
                    value: "\(Int(analytics.clientROI))%",
                    subtitle: "Повернення інвестицій",
                    color: .orange
                )
            }
            
            // LTV по сегментам
            VStack(alignment: .leading, spacing: 8) {
                Text("LTV по сегментах")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                ForEach(analytics.ltvBySegment, id: \.segment) { data in
                    LTVSegmentRow(data: data)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct LTVCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct LTVSegmentRow: View {
    let data: LTVSegmentData
    
    var body: some View {
        HStack {
            Text(data.segment)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("₴\(Int(data.averageLTV))")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(data.color)
                Text("\(data.clientCount) клієнтів")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// Client Retention Analysis
struct ClientRetentionView: View {
    let analytics: ClientAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Утримання клієнтів")
                .font(.headline)
                .fontWeight(.semibold)
            
            // Основные метрики удержания
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                RetentionCard(
                    title: "Загальне утримання",
                    value: "\(Int(analytics.overallRetention))%",
                    trend: analytics.retentionTrend,
                    color: .green
                )
                
                RetentionCard(
                    title: "Повторні візити",
                    value: "\(Int(analytics.repeatVisitRate))%",
                    trend: analytics.repeatVisitTrend,
                    color: .blue
                )
                
                RetentionCard(
                    title: "Активні клієнти",
                    value: "\(analytics.activeClientsCount)",
                    trend: analytics.activeClientsTrend,
                    color: .purple
                )
                
                RetentionCard(
                    title: "Час життя",
                    value: "\(Int(analytics.averageLifetime)) міс",
                    trend: analytics.lifetimeTrend,
                    color: .orange
                )
            }
            
            // График удержания по месяцам
            VStack(alignment: .leading, spacing: 12) {
                Text("Когорта утримання")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if !analytics.retentionCohorts.isEmpty {
                    Chart {
                        ForEach(analytics.retentionCohorts, id: \.month) { cohort in
                            LineMark(
                                x: .value("Місяць", cohort.month),
                                y: .value("Утримання", cohort.retentionRate)
                            )
                            .foregroundStyle(.blue.gradient)
                            .lineStyle(StrokeStyle(lineWidth: 3))
                        }
                    }
                    .frame(height: 150)
                    .chartXAxis {
                        AxisMarks { _ in
                            AxisGridLine()
                            AxisValueLabel()
                        }
                    }
                    .chartYAxis {
                        AxisMarks { _ in
                            AxisGridLine()
                            AxisValueLabel()
                        }
                    }
                } else {
                    EmptyChartView(message: "Недостатньо даних для аналізу")
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct RetentionCard: View {
    let title: String
    let value: String
    let trend: TrendDirection
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(color)
                
                Spacer()
                
                TrendIndicator(direction: trend)
            }
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

// Client Churn Analysis
struct ClientChurnView: View {
    let analytics: ClientAnalytics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Аналіз відтоку клієнтів")
                .font(.headline)
                .fontWeight(.semibold)
            
            // Основные метрики оттока
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                ChurnCard(
                    title: "Рівень відтоку",
                    value: "\(String(format: "%.1f", analytics.churnRate))%",
                    subtitle: "За останній місяць",
                    color: .red,
                    trend: analytics.churnTrend
                )
                
                ChurnCard(
                    title: "Ризик відтоку",
                    value: "\(analytics.atRiskClients)",
                    subtitle: "Клієнтів в ризику",
                    color: .orange,
                    trend: analytics.atRiskTrend
                )
                
                ChurnCard(
                    title: "Вартість відтоку",
                    value: "₴\(Int(analytics.churnCost))",
                    subtitle: "Втрачена виручка",
                    color: .purple,
                    trend: analytics.churnCostTrend
                )
                
                ChurnCard(
                    title: "Час до відтоку",
                    value: "\(Int(analytics.averageTimeToChurn)) днів",
                    subtitle: "В середньому",
                    color: .blue,
                    trend: analytics.timeToChurnTrend
                )
            }
            
            // Причини оттока
            VStack(alignment: .leading, spacing: 8) {
                Text("Основні причини відтоку")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                ForEach(analytics.churnReasons, id: \.reason) { data in
                    ChurnReasonRow(data: data)
                }
            }
            
            // Рекомендации по удержанию
            VStack(alignment: .leading, spacing: 8) {
                Text("Рекомендації щодо утримання")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                ForEach(analytics.retentionRecommendations, id: \.title) { recommendation in
                    RecommendationRow(
                        icon: recommendation.icon,
                        title: recommendation.title,
                        subtitle: recommendation.description,
                        color: recommendation.priority == .high ? .red : recommendation.priority == .medium ? .orange : .green
                    )
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct ChurnCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    let trend: TrendDirection
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(value)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(color)
                    
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                
                Spacer()
                
                TrendIndicator(direction: trend)
            }
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct ChurnReasonRow: View {
    let data: ChurnReasonData
    
    var body: some View {
        HStack {
            Circle()
                .fill(data.color)
                .frame(width: 8, height: 8)
            
            Text(data.reason)
                .font(.subheadline)
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(data.count) клієнтів")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text("\(Int(data.percentage))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Client Analytics Data Models

struct ClientAnalytics {
    // Сегментация
    let vipClients: [Client]
    let regularClients: [Client]
    let newClients: [Client]
    let dormantClients: [Client]
    
    let vipPercentage: Double
    let regularPercentage: Double
    let newPercentage: Double
    let dormantPercentage: Double
    
    let detailedSegments: [ClientSegmentDetail]
    
    // LTV
    let averageLTV: Double
    let maxLTV: Double
    let predictedLTV: Double
    let clientROI: Double
    let ltvBySegment: [LTVSegmentData]
    
    // Retention
    let overallRetention: Double
    let repeatVisitRate: Double
    let activeClientsCount: Int
    let averageLifetime: Double
    
    let retentionTrend: TrendDirection
    let repeatVisitTrend: TrendDirection
    let activeClientsTrend: TrendDirection
    let lifetimeTrend: TrendDirection
    
    let retentionCohorts: [RetentionCohort]
    
    // Churn
    let churnRate: Double
    let atRiskClients: Int
    let churnCost: Double
    let averageTimeToChurn: Double
    
    let churnTrend: TrendDirection
    let atRiskTrend: TrendDirection
    let churnCostTrend: TrendDirection
    let timeToChurnTrend: TrendDirection
    
    let churnReasons: [ChurnReasonData]
    let retentionRecommendations: [RetentionRecommendation]
    
    static func calculate(clients: [Client], appointments: [Appointment]) -> ClientAnalytics {
        let calendar = Calendar.current
        let now = Date()
        let threeMonthsAgo = calendar.date(byAdding: .month, value: -3, to: now) ?? now
        let sixMonthsAgo = calendar.date(byAdding: .month, value: -6, to: now) ?? now
        
        // Сегментация клиентов
        let totalClients = clients.count
        
        let vipClients = clients.filter { client in
            let clientAppointments = appointments.filter { $0.clientName == client.fullName }
            let totalSpent = clientAppointments.reduce(0) { $0 + $1.amount }
            return totalSpent > 5000 // VIP если потратил больше 5000 грн
        }
        
        let regularClients = clients.filter { client in
            let clientAppointments = appointments.filter { $0.clientName == client.fullName }
            let totalSpent = clientAppointments.reduce(0) { $0 + $1.amount }
            let lastVisit = clientAppointments.max(by: { $0.date < $1.date })?.date
            return totalSpent >= 1000 && totalSpent <= 5000 && 
                   (lastVisit ?? Date.distantPast) > threeMonthsAgo
        }
        
        let newClients = clients.filter { client in
            let clientAppointments = appointments.filter { $0.clientName == client.fullName }
            return clientAppointments.count <= 2
        }
        
        let dormantClients = clients.filter { client in
            let clientAppointments = appointments.filter { $0.clientName == client.fullName }
            let lastVisit = clientAppointments.max(by: { $0.date < $1.date })?.date
            return (lastVisit ?? Date.distantPast) < sixMonthsAgo
        }
        
        let vipPercentage = totalClients > 0 ? Double(vipClients.count) / Double(totalClients) * 100 : 0
        let regularPercentage = totalClients > 0 ? Double(regularClients.count) / Double(totalClients) * 100 : 0
        let newPercentage = totalClients > 0 ? Double(newClients.count) / Double(totalClients) * 100 : 0
        let dormantPercentage = totalClients > 0 ? Double(dormantClients.count) / Double(totalClients) * 100 : 0
        
        // Calculate average revenues for each segment
        let vipAvgRevenue = vipClients.isEmpty ? 0.0 : vipClients.compactMap { client in
            appointments.filter { $0.clientName == client.fullName }.reduce(0.0) { $0 + $1.amount }
        }.reduce(0.0, +) / Double(vipClients.count)
        
        let regularAvgRevenue = regularClients.isEmpty ? 0.0 : regularClients.compactMap { client in
            appointments.filter { $0.clientName == client.fullName }.reduce(0.0) { $0 + $1.amount }
        }.reduce(0.0, +) / Double(regularClients.count)
        
        let newAvgRevenue = newClients.isEmpty ? 0.0 : newClients.compactMap { client in
            appointments.filter { $0.clientName == client.fullName }.reduce(0.0) { $0 + $1.amount }
        }.reduce(0.0, +) / Double(newClients.count)
        
        let dormantAvgRevenue = dormantClients.isEmpty ? 0.0 : dormantClients.compactMap { client in
            appointments.filter { $0.clientName == client.fullName }.reduce(0.0) { $0 + $1.amount }
        }.reduce(0.0, +) / Double(dormantClients.count)
        
        // Detailed segments
        let detailedSegments: [ClientSegmentDetail] = [
            ClientSegmentDetail(
                name: "VIP клієнти", 
                description: "Більше 5000 грн витрат", 
                count: vipClients.count,
                avgRevenue: vipAvgRevenue,
                color: .purple
            ),
            ClientSegmentDetail(
                name: "Постійні клієнти",
                description: "1000-5000 грн, активні",
                count: regularClients.count,
                avgRevenue: regularAvgRevenue,
                color: .green
            ),
            ClientSegmentDetail(
                name: "Нові клієнти",
                description: "До 2 візитів",
                count: newClients.count,
                avgRevenue: newAvgRevenue,
                color: .blue
            ),
            ClientSegmentDetail(
                name: "Спляче клієнти",
                description: "Не відвідували 6+ місяців",
                count: dormantClients.count,
                avgRevenue: dormantAvgRevenue,
                color: .orange
            )
        ]
        
        // LTV calculation
        let totalRevenue = appointments.reduce(0) { $0 + $1.amount }
        let averageLTV = totalClients > 0 ? totalRevenue / Double(totalClients) : 0
        let maxLTV = clients.compactMap { client in
            appointments.filter { $0.clientName == client.fullName }.reduce(0) { $0 + $1.amount }
        }.max() ?? 0
        let predictedLTV = averageLTV * 1.5 // Прогноз роста на 50%
        let clientROI = 85.0 // Примерное значение ROI
        
        let ltvBySegment: [LTVSegmentData] = [
            LTVSegmentData(segment: "VIP", averageLTV: maxLTV * 0.8, clientCount: vipClients.count, color: .purple),
            LTVSegmentData(segment: "Постійні", averageLTV: averageLTV * 1.2, clientCount: regularClients.count, color: .green),
            LTVSegmentData(segment: "Нові", averageLTV: averageLTV * 0.6, clientCount: newClients.count, color: .blue),
            LTVSegmentData(segment: "Спляче", averageLTV: averageLTV * 0.3, clientCount: dormantClients.count, color: .orange)
        ]
        
        // Retention metrics (примерные значения)
        let overallRetention = 78.5
        let repeatVisitRate = 65.2
        let activeClientsCount = clients.count - dormantClients.count
        let averageLifetime = 18.5
        
        let retentionCohorts = generateRetentionCohorts()
        
        // Churn metrics
        let churnRate = 12.5
        let atRiskClients = Int(Double(totalClients) * 0.15) // 15% в риске
        let churnCost = averageLTV * Double(atRiskClients) * 0.3
        let averageTimeToChurn = 120.0
        
        let churnReasons: [ChurnReasonData] = [
            ChurnReasonData(reason: "Висока вартість", count: 8, percentage: 35.0, color: .red),
            ChurnReasonData(reason: "Якість сервісу", count: 5, percentage: 22.0, color: .orange),
            ChurnReasonData(reason: "Зміна потреб", count: 4, percentage: 18.0, color: .blue),
            ChurnReasonData(reason: "Конкуренти", count: 3, percentage: 13.0, color: .purple),
            ChurnReasonData(reason: "Інші причини", count: 3, percentage: 12.0, color: .gray)
        ]
        
        let retentionRecommendations: [RetentionRecommendation] = [
            RetentionRecommendation(
                title: "Програма лояльності",
                description: "Впровадити систему знижок для постійних клієнтів",
                icon: "gift.fill",
                priority: .high
            ),
            RetentionRecommendation(
                title: "Персоналізація послуг",
                description: "Адаптувати процедури під індивідуальні потреби",
                icon: "person.fill.checkmark",
                priority: .high
            ),
            RetentionRecommendation(
                title: "Зворотний зв'язок",
                description: "Регулярно збирати відгуки клієнтів",
                icon: "message.fill",
                priority: .medium
            ),
            RetentionRecommendation(
                title: "Нагадування про візити",
                description: "Автоматичні повідомлення для повторних записів",
                icon: "calendar.badge.clock",
                priority: .medium
            )
        ]
        
        return ClientAnalytics(
            vipClients: vipClients,
            regularClients: regularClients,
            newClients: newClients,
            dormantClients: dormantClients,
            vipPercentage: vipPercentage,
            regularPercentage: regularPercentage,
            newPercentage: newPercentage,
            dormantPercentage: dormantPercentage,
            detailedSegments: detailedSegments,
            averageLTV: averageLTV,
            maxLTV: maxLTV,
            predictedLTV: predictedLTV,
            clientROI: clientROI,
            ltvBySegment: ltvBySegment,
            overallRetention: overallRetention,
            repeatVisitRate: repeatVisitRate,
            activeClientsCount: activeClientsCount,
            averageLifetime: averageLifetime,
            retentionTrend: .up(5.2),
            repeatVisitTrend: .up(3.8),
            activeClientsTrend: .up(8.1),
            lifetimeTrend: .up(2.5),
            retentionCohorts: retentionCohorts,
            churnRate: churnRate,
            atRiskClients: atRiskClients,
            churnCost: churnCost,
            averageTimeToChurn: averageTimeToChurn,
            churnTrend: .down(2.3),
            atRiskTrend: .down(1.8),
            churnCostTrend: .down(5.1),
            timeToChurnTrend: .up(12.0),
            churnReasons: churnReasons,
            retentionRecommendations: retentionRecommendations
        )
    }
    
    private static func generateRetentionCohorts() -> [RetentionCohort] {
        return [
            RetentionCohort(month: "Січ", retentionRate: 85.0),
            RetentionCohort(month: "Лют", retentionRate: 78.0),
            RetentionCohort(month: "Бер", retentionRate: 82.0),
            RetentionCohort(month: "Кві", retentionRate: 75.0),
            RetentionCohort(month: "Тра", retentionRate: 80.0),
            RetentionCohort(month: "Чер", retentionRate: 77.0)
        ]
    }
}

// Supporting Data Structures
struct ClientSegmentDetail {
    let name: String
    let description: String
    let count: Int
    let avgRevenue: Double
    let color: Color
}

struct LTVSegmentData {
    let segment: String
    let averageLTV: Double
    let clientCount: Int
    let color: Color
}

struct RetentionCohort {
    let month: String
    let retentionRate: Double
}

struct ChurnReasonData {
    let reason: String
    let count: Int
    let percentage: Double
    let color: Color
}

struct RetentionRecommendation {
    let title: String
    let description: String
    let icon: String
    let priority: Priority
    
    enum Priority {
        case high, medium, low
    }
} 