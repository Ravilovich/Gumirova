//
//  MainTabView.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI
import UIKit

struct MainTabView: View {
    @State private var selectedTab = 2 // 0: Аналитика, 1: Клиенты, 2: Записи (по умолчанию), 3: Препараты, 4: More (Косметика + Налаштування)
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    @StateObject private var appointmentsViewModel = AppointmentsViewModel()
    
    var body: some View {
        Group {
            switch selectedTab {
            case 0:
                AnalyticsView()
                    .environmentObject(clientsViewModel)
                    .environmentObject(appointmentsViewModel)
                    .environmentObject(adminViewModel)
            case 1:
                ClientsView()
                    .environmentObject(clientsViewModel)
                    .environmentObject(adminViewModel)
            case 2:
                AppointmentsView()
                    .environmentObject(appointmentsViewModel)
                    .environmentObject(adminViewModel)
                    .environmentObject(clientsViewModel)
            case 3:
                ProcedureInventoryView()
                    .environmentObject(adminViewModel)
            case 4:
                MoreView()
                    .environmentObject(adminViewModel)
                    .environmentObject(clientsViewModel)
            default:
                AppointmentsView()
                    .environmentObject(appointmentsViewModel)
                    .environmentObject(adminViewModel)
                    .environmentObject(clientsViewModel)
            }
        }
        .safeAreaInset(edge: .bottom) {
            ElegantTouchBar(selectedTab: $selectedTab)
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 8)
        }
        .onAppear {
            // Загружаем данные только при первом запуске приложения
            adminViewModel.loadDataIfNeeded()
            clientsViewModel.loadAllData()
            appointmentsViewModel.loadAppointmentsIfNeeded()
        }
        .onChange(of: adminViewModel.shouldNavigateToSettings) { shouldNavigate in
            if shouldNavigate {
                print("DEBUG: MainTabView получил флаг навигации к настройкам")
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    selectedTab = 4 // More tab
                }
                // Сбрасываем флаг навигации, но оставляем флаг переключения на настройки
                adminViewModel.shouldNavigateToSettings = false
            }
        }
    }
}

// MARK: - ElegantTouchBar Component
struct ElegantTouchBar: View {
    @Binding var selectedTab: Int
    @Namespace private var selectionNamespace
    
    private let tabs = [
        TabItem(icon: "chart.bar", filledIcon: "chart.bar.fill", title: "Аналітика", color: Color(red: 0.31, green: 0.67, blue: 0.99), gradient: [Color(red: 0.31, green: 0.67, blue: 0.99), Color(red: 0.46, green: 0.76, blue: 1.0)]),
        TabItem(icon: "person.3", filledIcon: "person.3.fill", title: "Клієнти", color: Color(red: 0.26, green: 0.91, blue: 0.48), gradient: [Color(red: 0.26, green: 0.91, blue: 0.48), Color(red: 0.36, green: 0.97, blue: 0.58)]),
        TabItem(icon: "calendar", filledIcon: "calendar.circle.fill", title: "Записи", color: Color(red: 0.98, green: 0.55, blue: 0.28), gradient: [Color(red: 0.98, green: 0.55, blue: 0.28), Color(red: 1.0, green: 0.65, blue: 0.38)]),
        TabItem(icon: "pills", filledIcon: "pills.fill", title: "Препарати", color: Color(red: 0.72, green: 0.90, blue: 0.72), gradient: [Color(red: 0.72, green: 0.90, blue: 0.72), Color(red: 0.82, green: 1.0, blue: 0.82)]),
        TabItem(icon: "ellipsis", filledIcon: "ellipsis.circle.fill", title: "Більше", color: Color.white.opacity(0.7), gradient: [Color.white.opacity(0.7), Color.white.opacity(0.9)])
    ]
    
    var body: some View {
        ZStack {
            // Фон: полупрозрачный блюр с тонкой градиентной обводкой
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.xl, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.xl, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [AppTheme.Colors.primary.opacity(0.15), Color.white.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ), lineWidth: 1
                        )
                )
                .shadow(color: AppTheme.Shadow.medium, radius: 12, x: 0, y: 6)

            HStack(spacing: 8) {
                ForEach(0..<tabs.count, id: \.self) { index in
                    ElegantTabButton(
                        tab: tabs[index],
                        isSelected: selectedTab == index,
                        selectionNamespace: selectionNamespace,
                        action: {
                            let generator = UIImpactFeedbackGenerator(style: .soft)
                            generator.impactOccurred()
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                                selectedTab = index
                            }
                        }
                    )
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
        .frame(height: 86)
    }
    

}

// MARK: - TabItem Model
struct TabItem {
    let icon: String
    let filledIcon: String
    let title: String
    let color: Color
    let gradient: [Color]
}

// MARK: - ElegantTabButton Component
struct ElegantTabButton: View {
    let tab: TabItem
    let isSelected: Bool
    var selectionNamespace: Namespace.ID
    let action: () -> Void
    @State private var isPressed = false
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                ZStack(alignment: .bottom) {
                    if isSelected {
                        Circle()
                            .fill(tab.color)
                            .frame(width: 36, height: 36)
                            .shadow(color: tab.color.opacity(0.35), radius: 10, x: 0, y: 6)
                            .matchedGeometryEffect(id: "bg", in: selectionNamespace)
                    }

                    Image(systemName: isSelected ? tab.filledIcon : tab.icon)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(isSelected ? .white : AppTheme.Colors.primaryText.opacity(0.85))
                        .scaleEffect(isSelected ? 1.06 : 1.0)
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
                }
                .frame(width: 48, height: 40)

                // Подпись под активной иконкой
                if isSelected {
                    Text(tab.title)
                        .font(AppTheme.Typography.tabTitle)
                        .foregroundColor(AppTheme.Colors.primaryText)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                        .animation(.easeInOut(duration: 0.2), value: isSelected)
                } else {
                    // Плейсхолдер для выравнивания высот
                    Color.clear.frame(height: 14)
                }

                // Floating notch индикатор
                ZStack {
                    if isSelected {
                        Capsule(style: .continuous)
                            .fill(tab.color)
                            .frame(width: 18, height: 5)
                            .shadow(color: tab.color.opacity(0.25), radius: 6, x: 0, y: 3)
                            .transition(.scale.combined(with: .opacity))
                            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isSelected)
                    } else {
                        Color.clear.frame(width: 18, height: 5)
                    }
                }
                .frame(height: 8)
            }
            .frame(width: 64, height: 64)
            .contentShape(Rectangle())
            .scaleEffect(isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.12), value: isPressed)
        }
        .buttonStyle(PlainButtonStyle())
        .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, pressing: { pressing in
            withAnimation(.easeInOut(duration: 0.1)) {
                isPressed = pressing
            }
        }, perform: {})
    }
}

// MARK: - MoreView Component
struct MoreView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @State private var selectedMoreTab: MoreTab = .stock
    
    enum MoreTab: String, CaseIterable {
        case stock = "Косметика"
        case profile = "Профіль"
        case settings = "Налаштування"
        
        var icon: String {
            switch self {
            case .stock: return "cube.box"
            case .profile: return "person.circle"
            case .settings: return "gear"
            }
        }
        
        var filledIcon: String {
            switch self {
            case .stock: return "cube.box.fill"
            case .profile: return "person.circle.fill"
            case .settings: return "gear.circle.fill"
            }
        }
        
        var color: Color {
            switch self {
            case .stock: return .blue
            case .profile: return .blue
            case .settings: return .gray
            }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Верхний переключатель
                HStack(spacing: 0) {
                    ForEach(MoreTab.allCases, id: \.self) { tab in
                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedMoreTab = tab
                            }
                        }) {
                            VStack(spacing: 8) {
                                Image(systemName: selectedMoreTab == tab ? tab.filledIcon : tab.icon)
                                    .font(.system(size: selectedMoreTab == tab ? 24 : 20))
                                    .foregroundColor(selectedMoreTab == tab ? tab.color : .gray)
                                    .scaleEffect(selectedMoreTab == tab ? 1.1 : 1.0)
                                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedMoreTab)
                                
                                Text(tab.rawValue)
                                    .font(.system(size: selectedMoreTab == tab ? 16 : 14, weight: selectedMoreTab == tab ? .semibold : .regular))
                                    .foregroundColor(selectedMoreTab == tab ? tab.color : .gray)
                                    .animation(.easeInOut(duration: 0.2), value: selectedMoreTab)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(selectedMoreTab == tab ? tab.color.opacity(0.1) : Color.clear)
                                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedMoreTab)
                            )
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top)
                
                // Контент
                Group {
                    switch selectedMoreTab {
                    case .stock:
                        StockView()
                            .environmentObject(adminViewModel)
                            .environmentObject(clientsViewModel)
                    case .profile:
                        ProfileView()
                    case .settings:
                        SettingsView()
                            .environmentObject(adminViewModel)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear {
            print("DEBUG: MoreView загружен")
        }
        .onChange(of: adminViewModel.shouldSwitchToSettingsTab) { shouldSwitch in
            if shouldSwitch {
                print("DEBUG: MoreView получил флаг переключения на настройки")
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    selectedMoreTab = .settings
                }
                // Сбрасываем флаг
                adminViewModel.shouldSwitchToSettingsTab = false
            }
        }
    }
}

#Preview {
    MainTabView()
        .environmentObject(ClientsViewModel())
        .environmentObject(AdminViewModel())
} 