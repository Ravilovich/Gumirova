//
//  OverviewView.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI

struct OverviewView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var showDataInfo = false
    @State private var refreshTrigger = UUID()
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Огляд")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .padding()
                
                // Информационная панель состояния данных
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(.blue)
                        Text("Стан даних")
                            .font(.headline)
                            .fontWeight(.semibold)
                        Spacer()
                        Button("Деталі") {
                            showDataInfo = true
                        }
                        .foregroundColor(.blue)
                    }
                    
                    DataStatusView(adminViewModel: adminViewModel)
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Быстрые действия
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "bolt.fill")
                            .foregroundColor(.purple)
                        Text("Швидкі дії")
                            .font(.headline)
                            .fontWeight(.semibold)
                    }
                    
                                        HStack(spacing: 15) {
                        NavigationLink(destination: ClientsView()) {
                            QuickActionButton(icon: "person.badge.plus", title: "Клієнти", color: .blue)
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        NavigationLink(destination: AppointmentsView()) {
                            QuickActionButton(icon: "calendar.badge.plus", title: "Записи", color: .green)
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        NavigationLink(destination: StockView()) {
                            QuickActionButton(icon: "cube.box", title: "Склад", color: .orange)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Панель управления данными
                if DataService.shared.hasAnyData() {
                    // Если есть старые данные - показываем очистку
                    VStack(spacing: 12) {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("Старі дані виявлені")
                                .font(.headline)
                                .fontWeight(.semibold)
                        }
                        
                        Text("Ці дані не ваші. Рекомендуємо очистити їх та почати з власних даних.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        Button(action: {
                            adminViewModel.clearOldDataAndStartFresh()
                        }) {
                            HStack {
                                Image(systemName: "trash.fill")
                                Text("Очистити старі дані")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.orange)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                } else if adminViewModel.procedureCategories.isEmpty {
                    // Если данных нет - показываем быстрое добавление процедур
                    VStack(spacing: 12) {
                        HStack {
                            Image(systemName: "wand.and.stars")
                                .foregroundColor(.purple)
                            Text("Швидке налаштування")
                                .font(.headline)
                                .fontWeight(.semibold)
                        }
                        
                        Text("Додати категорії процедур:\n• Ботулінотерапія\n• Збільшення губ")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        NavigationLink(destination: SettingsView()) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Перейти до налаштувань")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.purple)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }
                
                Spacer()
            }
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                adminViewModel.loadDataIfNeeded()
            }
            .refreshable {
                // Принудительно обновляем данные при pull-to-refresh
                adminViewModel.loadDataIfNeeded()
                refreshTrigger = UUID()
            }
            .onReceive(NotificationCenter.default.publisher(for: .dataCleared)) { _ in
                // Принудительно обновляем интерфейс после очистки данных
                refreshTrigger = UUID()
            }
            .id(refreshTrigger)
        }
        .sheet(isPresented: $showDataInfo) {
            DataInfoView(adminViewModel: adminViewModel)
        }
    }
}

struct QuickActionButton: View {
    let icon: String
    let title: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.tertiarySystemBackground))
        .cornerRadius(8)
    }
}

struct DataInfoView: View {
    @ObservedObject var adminViewModel: AdminViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showClearConfirmation = false
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 16) {
                Text(adminViewModel.getDataSummary())
                    .font(.body)
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(8)
                
                if DataService.shared.hasAnyData() {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Управління даними")
                            .font(.headline)
                        
                        // Информация о категориях процедур
                        if !adminViewModel.procedureCategories.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Ваші категорії процедур:")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                
                                ScrollView {
                                    VStack(alignment: .leading, spacing: 4) {
                                        ForEach(adminViewModel.procedureCategories, id: \.id) { category in
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text("• \(category.name)")
                                                    .font(.caption)
                                                    .fontWeight(.medium)
                                                ForEach(category.zones, id: \.id) { zone in
                                                    Text("  - \(zone.name) (\(zone.preparations.count) препаратів)")
                                                        .font(.caption2)
                                                        .foregroundColor(.secondary)
                                                }
                                            }
                                        }
                                    }
                                    .padding(8)
                                    .background(Color(.tertiarySystemBackground))
                                    .cornerRadius(6)
                                }
                                .frame(maxHeight: 150)
                            }
                            .padding(.bottom)
                        }
                        
                        Button(action: {
                            adminViewModel.createManualBackup()
                        }) {
                            HStack {
                                Image(systemName: "square.and.arrow.down")
                                Text("Створити резервну копію")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                        
                        Button(action: {
                            showClearConfirmation = true
                        }) {
                            HStack {
                                Image(systemName: "trash")
                                Text("Очистити всі дані")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.red)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Початок роботи")
                            .font(.headline)
                        
                        Text("1. Перейдіть у розділ 'Налаштування'\n2. Додайте процедури та кабінети\n3. Поверніться та додайте клієнтів\n4. Створіть записи")
                            .font(.body)
                            .padding()
                            .background(Color(.secondarySystemBackground))
                            .cornerRadius(8)
                    }
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Інформація про дані")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Закрити") { dismiss() }
                }
            }
        }
        .alert("Очистити всі дані?", isPresented: $showClearConfirmation) {
            Button("Скасувати", role: .cancel) { }
            Button("Очистити", role: .destructive) {
                adminViewModel.clearOldDataAndStartFresh()
                dismiss()
            }
        } message: {
            Text("Це видалить ВСІ дані: клієнтів, записи, процедури та товари.\n\nЯкщо у вас є цінні процедури з симулятора - спочатку створіть резервну копію.\n\nДію неможливо скасувати.")
        }
    }
}

struct DataStatusView: View {
    @ObservedObject var adminViewModel: AdminViewModel
    
    var body: some View {
        let products = DataService.shared.loadProducts()
        let clients = DataService.shared.loadClients()
        let appointments = DataService.shared.loadAppointments()
        let categories = adminViewModel.procedureCategories
        
        let hasData = !products.isEmpty || !clients.isEmpty || !appointments.isEmpty || !categories.isEmpty
        
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(hasData ? "✅ Дані завантажені" : "⚠️ Дані відсутні")
                    .font(.subheadline)
                    .foregroundColor(hasData ? .green : .orange)
                
                if hasData && categories.isEmpty && (!products.isEmpty || !clients.isEmpty || !appointments.isEmpty) {
                    Spacer()
                    Text("⚠️ Старі дані")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(4)
                } else if !categories.isEmpty {
                    Spacer()
                    Text("✅ Ваші дані")
                        .font(.caption)
                        .foregroundColor(.green)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(4)
                }
            }
            
            if hasData {
                VStack(alignment: .leading, spacing: 4) {
                    if !clients.isEmpty {
                        Text("👥 Клієнти: \(clients.count)\(categories.isEmpty ? " (не ваші)" : "")")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    if !appointments.isEmpty {
                        Text("📅 Записи: \(appointments.count)\(categories.isEmpty ? " (не ваші)" : "")")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    if !products.isEmpty {
                        Text("📦 Товари: \(products.count)\(categories.isEmpty ? " (не ваші)" : "")")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    if !categories.isEmpty {
                        Text("⚕️ Категорії процедур: \(categories.count)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.top, 4)
                
                if !categories.isEmpty {
                    Text("✅ Ваші дані завантажені")
                        .font(.caption)
                        .foregroundColor(.green)
                        .fontWeight(.medium)
                        .padding(.top, 4)
                } else if !products.isEmpty || !clients.isEmpty || !appointments.isEmpty {
                    Text("Рекомендуємо очистити старі дані та почати з нуля")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .fontWeight(.medium)
                        .padding(.top, 4)
                }
            } else {
                Text("Почніть з додавання процедур у розділі Налаштування")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

#Preview {
    OverviewView()
        .environmentObject(AdminViewModel())
} 