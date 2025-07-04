//
//  MainTabView.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0 // 0: Огляд, 1: Клиенты, 2: Записи, 3: Препараты, 4: Косметика, 5: Більше
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    
    var body: some View {
        TabView(selection: $selectedTab) {
            OverviewView()
                .environmentObject(adminViewModel)
                .tabItem {
                    Image(systemName: selectedTab == 0 ? "house.fill" : "house")
                        .foregroundColor(selectedTab == 0 ? .accentColor : .gray)
                    Text("Огляд")
                        .foregroundColor(selectedTab == 0 ? .accentColor : .gray)
                }
                .tag(0)
            
            ClientsView()
                .environmentObject(clientsViewModel)
                .environmentObject(adminViewModel)
                .tabItem {
                    Image(systemName: selectedTab == 1 ? "person.3.fill" : "person.3")
                        .foregroundColor(selectedTab == 1 ? .accentColor : .gray)
                    Text("Клієнти")
                        .foregroundColor(selectedTab == 1 ? .accentColor : .gray)
                }
                .tag(1)
            
            AppointmentsView()
                .environmentObject(AppointmentsViewModel())
                .environmentObject(adminViewModel)
                .environmentObject(clientsViewModel)
                .tabItem {
                    Image(systemName: selectedTab == 2 ? "calendar.circle.fill" : "calendar")
                        .foregroundColor(selectedTab == 2 ? .accentColor : .gray)
                    Text("Записи")
                        .foregroundColor(selectedTab == 2 ? .accentColor : .gray)
                }
                .tag(2)
            
            ProcedureInventoryView()
                .environmentObject(adminViewModel)
                .tabItem {
                    Image(systemName: selectedTab == 3 ? "pills.fill" : "pills")
                        .foregroundColor(selectedTab == 3 ? .accentColor : .gray)
                    Text("Препарати")
                        .foregroundColor(selectedTab == 3 ? .accentColor : .gray)
                }
                .tag(3)
            
            StockView()
                .environmentObject(adminViewModel)
                .environmentObject(clientsViewModel)
                .tabItem {
                    Image(systemName: selectedTab == 4 ? "cube.box.fill" : "cube.box")
                        .foregroundColor(selectedTab == 4 ? .accentColor : .gray)
                    Text("Косметика")
                        .foregroundColor(selectedTab == 4 ? .accentColor : .gray)
                }
                .tag(4)
            
            MoreTabView()
                .tabItem {
                    Image(systemName: selectedTab == 5 ? "ellipsis.circle.fill" : "ellipsis.circle")
                        .foregroundColor(selectedTab == 5 ? .accentColor : .gray)
                    Text("Більше")
                        .foregroundColor(selectedTab == 5 ? .accentColor : .gray)
                }
                .tag(5)
        }
        .onAppear {
            // Загружаем данные при старте приложения
            adminViewModel.loadDataIfNeeded()
            clientsViewModel.loadClientsIfNeeded()
        }
    }
}

struct MoreTabView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    
    var body: some View {
        NavigationView {
            List {
                NavigationLink(destination: AnalyticsView()) {
                    Label("Аналітика", systemImage: "chart.bar")
                }
                NavigationLink(destination: SettingsView()) {
                    Label("Налаштування", systemImage: "gear")
                }
            }
            .navigationTitle("Більше")
        }
    }
}

#Preview {
    MainTabView()
        .environmentObject(ClientsViewModel())
        .environmentObject(AdminViewModel())
} 