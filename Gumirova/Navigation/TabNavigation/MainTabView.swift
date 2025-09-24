//
//  MainTabView.swift
//  
//
//  
//

import SwiftUI
import UIKit

struct MainTabView: View {
    @State private var selectedTab = 2 // 0: Аналітика, 1: Клієнти, 2: Записи, 3: Косметика, 4: Профіль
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
                StockView()
                    .environmentObject(adminViewModel)
                    .environmentObject(clientsViewModel)
            case 4:
                ProfileView()
                    .environmentObject(adminViewModel)
            default:
                AppointmentsView()
                    .environmentObject(appointmentsViewModel)
                    .environmentObject(adminViewModel)
                    .environmentObject(clientsViewModel)
            }
        }
        .safeAreaInset(edge: .bottom) {
            ElegantTouchBar(selectedTab: $selectedTab)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
        }
        .onAppear {
            // Загружаем данные только при первом запуске приложения
            adminViewModel.loadDataIfNeeded()
            Task { await clientsViewModel.loadAllData() }
            appointmentsViewModel.loadAppointmentsIfNeeded()
        }
        .onChange(of: adminViewModel.shouldNavigateToProfile) { shouldNavigate in
            if shouldNavigate {
                print("DEBUG: MainTabView получил флаг навигации к профілю")
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    selectedTab = 4 // Профіль таб
                }
                adminViewModel.shouldNavigateToProfile = false
            }
        }
        .onChange(of: adminViewModel.shouldSwitchToProfileTab) { shouldSwitch in
            if shouldSwitch {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    selectedTab = 4
                }
                adminViewModel.shouldSwitchToProfileTab = false
            }
        }
    }
}

// ElegantTouchBar Component
struct ElegantTouchBar: View {
    @Binding var selectedTab: Int
    private let tabs = [
        TabItem(icon: "chart.bar", filledIcon: "chart.bar.fill", title: "Аналітика"),
        TabItem(icon: "person.2", filledIcon: "person.2.fill", title: "Клієнти"),
        TabItem(icon: "calendar", filledIcon: "calendar.badge.clock", title: "Записи"),
        TabItem(icon: "cube.box", filledIcon: "cube.box.fill", title: "Косметика"),
        TabItem(icon: "person.crop.circle", filledIcon: "person.crop.circle.fill", title: "Профіль")
    ]

    @Namespace private var highlightNamespace

    var body: some View {
        ZStack(alignment: .topLeading) {
            basePanelBackground
            buttonRow
        }
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.lg, style: .continuous))
        .frame(height: 52)
    }

    private var basePanelBackground: some View {
        RoundedRectangle(cornerRadius: AppTheme.CornerRadius.lg, style: .continuous)
            .fill(.regularMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.lg, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.42), AppTheme.Colors.primary.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
                    .blendMode(.plusLighter)
            )
            .shadow(color: AppTheme.Shadow.medium.opacity(0.38), radius: 14, x: 0, y: 0)
            .overlay(
                LinearGradient(
                    colors: [Color.white.opacity(0.45), Color.white.opacity(0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .mask(
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.lg, style: .continuous)
                        .stroke(lineWidth: 1.2)
                )
            )
            .background(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.lg, style: .continuous)
                    .fill(Color.white.opacity(0.45))
                    .blur(radius: 18)
                    .mask(
                        RoundedRectangle(cornerRadius: AppTheme.CornerRadius.lg, style: .continuous)
                    )
            )
    }

    private var buttonRow: some View {
        HStack(spacing: 0) {
            ForEach(0..<tabs.count, id: \.self) { index in
                tabButton(for: index)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
    }

    private func tabButton(for index: Int) -> some View {
        ElegantTabButton(
            tab: tabs[index],
            isSelected: selectedTab == index,
            action: {
                let generator = UIImpactFeedbackGenerator(style: .soft)
                generator.impactOccurred()
                withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                    selectedTab = index
                }
            }
        )
        .padding(.horizontal, 4)
        .background(alignment: .center) {
            if selectedTab == index {
                SegmentedHighlight()
                    .matchedGeometryEffect(id: "tabHighlight", in: highlightNamespace)
            }
        }
    }


}

// Liquid Glass Support
private struct SegmentedHighlight: View {
    private var cornerRadius: CGFloat { AppTheme.CornerRadius.lg - 12 }
    
    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Color.white.opacity(0.86))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.55), lineWidth: 0.8)
            )
            .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.7),
                                Color.white.opacity(0.2)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .blendMode(.softLight)
            )
    }
}

// TabItem Model
struct TabItem {
    let icon: String
    let filledIcon: String
    let title: String
}

// ElegantTabButton Component
struct ElegantTabButton: View {
    let tab: TabItem
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Spacer(minLength: 0)
                Image(systemName: isSelected ? tab.filledIcon : tab.icon)
                    .symbolRenderingMode(.monochrome)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(isSelected ? AppTheme.Colors.primary : AppTheme.Colors.primaryText.opacity(0.7))
                Text(tab.title)
                    .font(AppTheme.Typography.tabTitle)
                    .foregroundColor(isSelected ? AppTheme.Colors.primary : AppTheme.Colors.secondaryText)
                Spacer(minLength: 0)
            }
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    MainTabView()
        .environmentObject(ClientsViewModel())
        .environmentObject(AdminViewModel())
} 
