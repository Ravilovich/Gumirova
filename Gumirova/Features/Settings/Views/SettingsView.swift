import SwiftUI
// Disambiguate global AppTheme from nested enum below
typealias ThemeKit = AppTheme

struct SettingsView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @StateObject private var backupService = BackupService.shared
    @State private var showingBackupList = false
    @State private var showingProcedureSettings = false
    @State private var showingCabinetSettings = false
    
    // Настройки приложения
    @AppStorage("app_theme") private var selectedTheme: AppTheme = .system
    @AppStorage("notifications_enabled") private var notificationsEnabled = true
    @AppStorage("appointment_reminder_enabled") private var appointmentReminderEnabled = true
    @AppStorage("appointment_reminder_time") private var appointmentReminderTime = 60
    @AppStorage("stock_alerts_enabled") private var stockAlertsEnabled = true
    @AppStorage("birthday_notifications_enabled") private var birthdayNotificationsEnabled = true
    @AppStorage("daily_reports_enabled") private var dailyReportsEnabled = true
    @AppStorage("daily_reports_time") private var dailyReportsTime = "23:00"
    
    enum AppTheme: String, CaseIterable {
    case light = "light"
    case dark = "dark"
        case system = "system"
    
    var displayName: String {
        switch self {
        case .light: return "Світлий"
        case .dark: return "Темний"
            case .system: return "Автоматичний"
        }
    }
    
    var icon: String {
        switch self {
            case .light: return "sun.max"
            case .dark: return "moon"
            case .system: return "circle.lefthalf.filled"
        }
    }
}
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 16) {
                    // MARK: - Основные настройки
                    SettingsSection(title: "Основні налаштування", icon: "gear") {
                        VStack(spacing: 12) {
                            // Тема оформления
                             SettingsRow(
                                icon: "paintbrush",
                                title: "Тема оформлення",
                                subtitle: selectedTheme.displayName,
                                 color: ThemeKit.Colors.primary
                            ) {
                                VStack(spacing: 8) {
                                    ForEach(AppTheme.allCases, id: \.self) { theme in
                                        ThemeOptionRow(
                                            theme: theme,
                                            isSelected: selectedTheme == theme
                                        ) {
                                            selectedTheme = theme
                                        }
                                    }
                                }
                            }
                            
                            Divider()
                            
                            // Уведомления
                             SettingsRow(
                                icon: "bell",
                                title: "Сповіщення",
                                subtitle: notificationsEnabled ? "Увімкнено" : "Вимкнено",
                                  color: ThemeKit.Colors.warning
                            ) {
                    NotificationSettingsView(
                                    notificationsEnabled: $notificationsEnabled,
                                    appointmentReminderEnabled: $appointmentReminderEnabled,
                                    appointmentReminderTime: $appointmentReminderTime,
                                    stockAlertsEnabled: $stockAlertsEnabled,
                                    birthdayNotificationsEnabled: $birthdayNotificationsEnabled,
                                    dailyReportsEnabled: $dailyReportsEnabled,
                                    dailyReportsTime: $dailyReportsTime
                    )
                            }
                        }
                }
                
                    // MARK: - Управление данными
                    SettingsSection(title: "Управління даними", icon: "folder") {
                        VStack(spacing: 12) {
                            // Резервное копирование
                            SettingsRow(
                                icon: "doc.on.clipboard.fill",
                                title: "Резервне копіювання",
                                subtitle: backupService.backups.isEmpty ? "Немає резервних копій" : "Останній: \(backupService.lastBackupDate?.formatted(date: .abbreviated, time: .shortened) ?? "Невідомо")",
                                color: .purple
                            ) {
                                BackupSettingsContent(
                                    backupService: backupService,
                                    showingBackupList: $showingBackupList
                                )
                }
                
                            Divider()
                            
                            // Процедуры
                             SettingsNavigationRow(
                                icon: "scissors",
                                title: "Процедури",
                                subtitle: "Налаштування та управління",
                                  color: ThemeKit.Colors.error
                            ) {
                                showingProcedureSettings = true
                            }
                            
                            Divider()
                            

                
                            // Кабинеты
                             SettingsNavigationRow(
                                icon: "building.2",
                                title: "Кабінети",
                                subtitle: "Адреси та локації",
                                  color: ThemeKit.Colors.primary
                            ) {
                                showingCabinetSettings = true
                            }
                            
                            Divider()
                            
                            // Загрузка данных из прайса
                             SettingsRow(
                                icon: "doc.text",
                                title: "Завантажити дані з прайсу",
                                subtitle: "Процедури та препарати зі встановленими цінами",
                                  color: ThemeKit.Colors.success
                            ) {
                                VStack(spacing: 12) {
                                    Text("Завантажить всі процедури та препарати з вашого прайсу.")
                                        .font(.subheadline)
                                        .multilineTextAlignment(.center)
                                    
                                    Text("⚠️ Увага: замінить існуючі дані!")
                                        .font(.caption)
                                .foregroundColor(.orange)
                                        .multilineTextAlignment(.center)
                                    
                                    Button("Завантажити дані") {
                                        adminViewModel.loadDataFromPriceList()
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(.green)
                                }
                                .padding(.vertical, 8)
                            }
                        }
                    }
                    
                    // MARK: - Информация о приложении
                    SettingsSection(title: "Про додаток", icon: "info.circle") {
                        VStack(spacing: 12) {
                            AppInfoView()
                    }
                }
                
                    // Дополнительное пространство снизу
                    Color.clear.frame(height: 50)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showingBackupList) {
            BackupListView(backupService: backupService)
        }
            .sheet(isPresented: $showingProcedureSettings) {
                ProcedureSettingsView()
                    .environmentObject(adminViewModel)
            }
            .sheet(isPresented: $showingCabinetSettings) {
                CabinetSettingsView()
                    .environmentObject(adminViewModel)
        }
        .onAppear {
            print("DEBUG: SettingsView загружен")
        }
        .onChange(of: adminViewModel.shouldShowProcedureSettings) { shouldShow in
            if shouldShow {
                print("DEBUG: SettingsView получил флаг открытия настроек процедур")
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    print("DEBUG: Открываем настройки процедур")
                    showingProcedureSettings = true
                    // Сбрасываем флаг
                    adminViewModel.shouldShowProcedureSettings = false
                }
            }
        }
    }
    }
}

// MARK: - Card Block Component
struct CardBlock<Content: View>: View {
    let icon: Image
    let iconColor: Color
    let iconSymbolColor: Color
    let title: String
    let subtitle: String
    @Binding var isExpanded: Bool
    let content: () -> Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: { isExpanded.toggle() }) {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(iconColor)
                            .frame(width: 32, height: 32)
                        icon
                            .foregroundColor(iconSymbolColor)
                            .font(.system(size: 16, weight: .medium))
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .foregroundColor(.secondary)
                        .animation(.easeInOut(duration: 0.2), value: isExpanded)
                }
            }
            .buttonStyle(.plain)
            
            if isExpanded {
                    content()
                    .padding(.top, 8)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.vertical, 4)
        .animation(.easeInOut(duration: 0.3), value: isExpanded)
    }
}

// MARK: - Zone Edit View
struct ZoneEditView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State var zone: Zone
    let isNew: Bool
    @State private var showAlert = false
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Назва та адреса")) {
                    TextField("Назва", text: $zone.name)
                    TextField("Адреса", text: $zone.address)
                }
                // Убрано поле isActive, так как его больше нет в структуре Zone
            }
            .navigationTitle(isNew ? "Нова адреса" : "Редагування")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") {
                        if zone.name.trimmingCharacters(in: .whitespaces).isEmpty {
                            showAlert = true
            } else {
                            if isNew {
                                adminViewModel.addZone(zone)
                            } else {
                                adminViewModel.updateZone(zone)
                            }
                            dismiss()
                        }
                    }
                }
            }
            .alert("Вкажіть назву адреси", isPresented: $showAlert) {
                Button("OK", role: .cancel) { }
            }
        }
    }
}

// MARK: - Zone List Screen
struct ZoneListScreen: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var showAddZone = false
    @State private var editingZone: Zone?
    @State private var newZone = Zone(name: "", address: "")
    @State private var showDeleteAlert = false
    @State private var zoneToDelete: Zone? = nil
    
    var body: some View {
        NavigationView {
            List {
                if adminViewModel.zones.isEmpty {
                    VStack(spacing: 16) {
                        Text("Немає адрес кабінетів").foregroundColor(.secondary)
                        Text("Натисніть + щоб додати нову адресу").foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .padding()
                    } else {
                    ForEach(adminViewModel.zones) { zone in
                        ZoneSimpleRow(zone: zone)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    zoneToDelete = zone
                                    showDeleteAlert = true
                                } label: {
                                    Label("Видалити", systemImage: "trash")
                                }
                                
                                Button {
                                    editingZone = zone
                                } label: {
                                    Label("Редагувати", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                    }
                }
            }
            .navigationTitle("Адреси кабінетів")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showAddZone = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddZone) {
                ZoneEditView(zone: newZone, isNew: true)
            }
            .sheet(item: $editingZone) { zone in
                ZoneEditView(zone: zone, isNew: false)
            }
            .alert("Видалити адресу?", isPresented: $showDeleteAlert) {
                Button("Скасувати", role: .cancel) {
                    zoneToDelete = nil
                }
                Button("Видалити", role: .destructive) {
                    if let zone = zoneToDelete {
                        adminViewModel.deleteZone(zone)
                    }
                    zoneToDelete = nil
                }
            } message: {
                if let zone = zoneToDelete {
                    Text("Ви впевнені, що хочете видалити адресу '\(zone.name)'?")
                }
            }
        }
    }
}

// MARK: - Zone Row
struct ZoneSimpleRow: View {
    let zone: Zone
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(zone.name)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Spacer()
                
                // Убрано индикатор статуса так как поле isActive больше не существует
            }
            
            Text(zone.address)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Procedure Categories Screen
struct ProcedureCategoriesScreen: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var showAddCategory = false
    @State private var editingCategory: ProcedureCategory?
    @State private var newCategory = ProcedureCategory(name: "", description: "", zones: [])
    
    var body: some View {
            List {
                if adminViewModel.procedureCategories.isEmpty {
                    VStack(spacing: 16) {
                        Text("Немає категорій процедур").foregroundColor(.secondary)
                        Text("Натисніть + щоб додати нову категорію").foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .padding()
                } else {
                    ForEach(adminViewModel.procedureCategories) { category in
                        NavigationLink(destination: ProcedureCategoryDetailView(category: category)) {
                            ProcedureCategorySimpleRow(category: category)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                adminViewModel.deleteProcedureCategory(category)
                            } label: {
                                Label("Видалити", systemImage: "trash")
                            }
                            
                            Button {
                                editingCategory = category
                            } label: {
                                Label("Редагувати", systemImage: "pencil")
                            }
                            .tint(.blue)
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddCategory) {
                ProcedureCategoryEditView(category: $newCategory, isNew: true) {
                    Task {
                        await adminViewModel.addProcedureCategory(newCategory)
                    }
                    newCategory = ProcedureCategory(name: "", description: "", zones: [])
                }
            }
            .sheet(item: $editingCategory) { category in
                if let index = adminViewModel.procedureCategories.firstIndex(where: { $0.id == category.id }) {
                    ProcedureCategoryEditView(
                        category: $adminViewModel.procedureCategories[index],
                        isNew: false
                    ) {
                        adminViewModel.saveProcedureCategories()
                    }
                }
            }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("AddProcedureCategory"))) { _ in
            showAddCategory = true
        }
    }
}

// MARK: - Category Row
struct ProcedureCategorySimpleRow: View {
    let category: ProcedureCategory
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(category.name)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text("\(category.zones.count) зон")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.15))
                    .foregroundColor(.blue)
                    .cornerRadius(4)
            }
            
            Text(category.description)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Category Detail View
struct ProcedureCategoryDetailView: View {
    let category: ProcedureCategory
    @EnvironmentObject var adminViewModel: AdminViewModel
    
    var body: some View {
        List {
            Section(header: Text("Інформація")) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(category.name)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text(category.description)
                        .font(.body)
                        .foregroundColor(.secondary)
                    
                            HStack {
                        Text("Зон: \(category.zones.count)")
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.15))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                        
                        Spacer()
                    }
                }
                .padding(.vertical, 4)
            }
            
            Section(header: Text("Зони")) {
                ForEach(category.zones) { zone in
                    NavigationLink(destination: ProcedureZoneDetailView(zone: zone, category: category)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(zone.name)
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Text("\(zone.preparations.count) препаратів")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .navigationTitle(category.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Zone Detail View
struct ProcedureZoneDetailView: View {
    let zone: ProcedureZone
    let category: ProcedureCategory
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var showEditZone = false
    @State private var editingPreparation: ZonePreparation?
    
    var body: some View {
        List {
            Section(header: Text("Інформація")) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(zone.name)
                        .font(.title2)
                        .fontWeight(.bold)
                }
                .padding(.vertical, 4)
            }
            
            Section(header: Text("Препарати")) {
                ForEach(zone.preparations) { preparation in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(preparation.displayName)
                                .font(.headline)
                            Spacer()
                            Button(action: { editingPreparation = preparation }) {
                                Image(systemName: "pencil")
                                    .foregroundColor(.blue)
                            }
                            .buttonStyle(.plain)
                        }
                        
                        HStack {
                            if !preparation.volume.isEmpty {
                                Text(preparation.volume)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            if !preparation.notes.isEmpty {
                                Text("Примітки: \(preparation.notes)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .navigationTitle(zone.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Редагувати") {
                    showEditZone = true
                }
            }
        }
        .sheet(isPresented: $showEditZone) {
            if let categoryIndex = adminViewModel.procedureCategories.firstIndex(where: { $0.id == category.id }),
               let zoneIndex = adminViewModel.procedureCategories[categoryIndex].zones.firstIndex(where: { $0.id == zone.id }) {
                ProcedureZoneEditView(
                    zone: $adminViewModel.procedureCategories[categoryIndex].zones[zoneIndex],
                    category: adminViewModel.procedureCategories[categoryIndex],
                    isNew: false
                )
            }
        }
    }
}

// MARK: - Preparation Row
struct PreparationDetailRow: View {
    let preparation: ZonePreparation
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(preparation.displayName)
                    .font(.headline)
                
                Spacer()
                
                Text("₴\(String(format: "%.0f", preparation.procedurePrice))")
                    .font(.headline)
                    .foregroundColor(.green)
            }
            
            HStack {
                if !preparation.volume.isEmpty {
                    Text(preparation.volume)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                
                Spacer()
                
                if !preparation.notes.isEmpty {
                    Text("Примітки: \(preparation.notes)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
            }
                            }
                        }
        .padding(.vertical, 2)
    }
}

// MARK: - Category Edit View
struct ProcedureCategoryEditView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var adminViewModel: AdminViewModel
    @Binding var category: ProcedureCategory
    let isNew: Bool
    var onSave: (() -> Void)? = nil
    
    @State private var showAddZone = false
    @State private var editingZone: ProcedureZone?
    @State private var newZone = ProcedureZone(name: "", preparations: [], baseDuration: 30)
    @State private var showAlert = false
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Основна інформація")) {
                    TextField("Назва категорії", text: $category.name)
                    TextField("Опис", text: $category.description)
                }
                
                Section(header: Text("Зони")) {
                    ForEach(category.zones) { zone in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(zone.name)
                                    .font(.headline)
                                Text("\(zone.preparations.count) препаратів")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                            }
                            Spacer()
                            Button(action: { editingZone = zone }) {
                                Image(systemName: "pencil")
                                    .foregroundColor(.blue)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .onDelete { indexSet in
                        category.zones.remove(atOffsets: indexSet)
                    }
                    
                    Button(action: { showAddZone = true }) {
                        Label("Додати зону", systemImage: "plus")
                    }
                }
                
                Section {
                    Toggle("Використовувати кількість одиниць", isOn: $category.usesUnits)
                    Toggle("Активна", isOn: $category.isActive)
                }
            }
            .navigationTitle(isNew ? "Нова категорія" : "Редагування")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") {
                        if category.name.trimmingCharacters(in: .whitespaces).isEmpty {
                            showAlert = true
                        } else {
                            onSave?()
                            dismiss()
                        }
                    }
                }
            }
            .alert("Вкажіть назву категорії", isPresented: $showAlert) {
                Button("OK", role: .cancel) { }
            }
            .sheet(isPresented: $showAddZone) {
                ProcedureZoneEditView(zone: $newZone, category: category, isNew: true)
            }
            .sheet(item: $editingZone) { zone in
                if let index = category.zones.firstIndex(where: { $0.id == zone.id }) {
                    ProcedureZoneEditView(zone: $category.zones[index], category: category, isNew: false)
                    }
                }
            }
        }
    }

// MARK: - Zone Edit View
struct ProcedureZoneEditView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var adminViewModel: AdminViewModel
    @Binding var zone: ProcedureZone
    let category: ProcedureCategory
    let isNew: Bool
    
    @State private var showAddPreparation = false
    @State private var editingPreparation: ZonePreparation?
    @State private var newPreparation = ZonePreparation(stockItemId: UUID(), displayName: "", volume: "")
    @State private var showAlert = false
    @State private var preparationWasSaved = false // 🔧 НОВОЕ: Флаг для отслеживания сохранения
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Інформація про зону")) {
                    TextField("Назва зони", text: $zone.name)
                }
                
                Section(header: Text("Препарати")) {
                    ForEach(zone.preparations) { preparation in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(preparation.displayName)
                                    .font(.headline)
                                Spacer()
                                Button(action: { editingPreparation = preparation }) {
                                    Image(systemName: "pencil")
                                        .foregroundColor(.blue)
                                }
                                .buttonStyle(.plain)
                            }
                            
                            HStack {
                                if !preparation.volume.isEmpty {
                                    Text(preparation.volume)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                if !preparation.notes.isEmpty {
                                    Text("Примітки: \(preparation.notes)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .onDelete { indexSet in
                        zone.preparations.remove(atOffsets: indexSet)
                    }
                    
                    Button(action: { showAddPreparation = true }) {
                        Label("Додати препарат", systemImage: "plus")
                    }
                }
            }
            .navigationTitle(isNew ? "Нова зона" : "Редагування зони")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") {
                        if zone.name.trimmingCharacters(in: .whitespaces).isEmpty {
                            showAlert = true
                        } else {
                            if isNew {
                                // Найти категорию и добавить зону
                                if let categoryIndex = adminViewModel.procedureCategories.firstIndex(where: { $0.id == category.id }) {
                                    adminViewModel.procedureCategories[categoryIndex].zones.append(zone)
                                    adminViewModel.saveProcedureCategories()
                                }
                            } else {
                                adminViewModel.saveProcedureCategories()
                            }
                            dismiss()
                        }
                    }
                }
            }
            .alert("Вкажіть назву зони", isPresented: $showAlert) {
                Button("OK", role: .cancel) { }
            }
            .sheet(isPresented: $showAddPreparation) {
                ZonePreparationEditView(preparation: $newPreparation, isNew: true, wasSaved: $preparationWasSaved)
                    .onDisappear {
                        // Добавляем препарат в зону только если он был сохранен
                        if preparationWasSaved && !newPreparation.displayName.trimmingCharacters(in: .whitespaces).isEmpty {
                            // Проверяем, что препарат еще не добавлен
                            if !zone.preparations.contains(where: { $0.id == newPreparation.id }) {
                                zone.preparations.append(newPreparation)
                                adminViewModel.saveProcedureCategories()
                                print("✅ Препарат '\(newPreparation.displayName)' добавлен в зону '\(zone.name)'")
                            }
                            // Сбрасываем форму и флаг для следующего добавления
                            newPreparation = ZonePreparation(stockItemId: UUID(), displayName: "", volume: "")
                            preparationWasSaved = false
                        }
                    }
            }
            .sheet(item: $editingPreparation) { preparation in
                if let index = zone.preparations.firstIndex(where: { $0.id == preparation.id }) {
                    ZonePreparationEditView(preparation: $zone.preparations[index], isNew: false, wasSaved: .constant(false))
                }
            }
        }
    }
}

// MARK: - Preparation Edit View
struct ZonePreparationEditView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var adminViewModel: AdminViewModel
    @Binding var preparation: ZonePreparation
    let isNew: Bool
    @Binding var wasSaved: Bool // 🔧 НОВОЕ: Флаг для отслеживания сохранения
    @State private var showAlert = false
    @State private var selectedStockItem: StockItem?
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Основна інформація")) {
                    TextField("Назва препарату", text: $preparation.displayName)
                    TextField("Об'єм (наприклад: 1мл)", text: $preparation.volume)
                
                    HStack {
                        Text("Ціна процедури")
                        Spacer()
                        TextField("0", value: $preparation.procedurePrice, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 120)
                        Text("UAH")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                // Новая секция для связи со складом
                Section(header: Text("Зв'язок зі складом"), footer: Text("При виборі цього препарату в процедурі буде автоматично списуватись вибраний препарат зі складу")) {
                    Menu {
                        Button("Не пов'язувати") {
                            selectedStockItem = nil
                        }
                        
                        ForEach(adminViewModel.stockItems.filter { $0.isActive }, id: \.id) { stockItem in
                            Button(stockItem.name) {
                                selectedStockItem = stockItem
                            }
                        }
                    } label: {
                        HStack {
                            Text("Препарат на складі")
                            Spacer()
                            Group {
                                if let stockItem = selectedStockItem {
                                    Text(stockItem.name)
                                        .foregroundColor(.blue)
                                } else {
                                    Text("Не вибрано")
                                        .foregroundColor(.secondary)
                                }
                            }
                            Image(systemName: "chevron.up.chevron.down")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                    }
                    
                    // Показываем информацию о связанном препарате
                    if let stockItem = selectedStockItem {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("Залишок:")
                                Spacer()
                                Text("\(stockItem.currentStock) \(stockItem.unitType.displayName)")
                                    .foregroundColor(stockItem.isLowStock ? .orange : .primary)
                            }
                            .font(.caption)
                            
                            if stockItem.isLowStock {
                                Text("⚠️ Мало залишків на складі")
                                    .font(.caption)
                                    .foregroundColor(.orange)
                            }
                        }
                    }
                }
            }
            .navigationTitle(isNew ? "Новий препарат" : "Редагування")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") {
                        print("🔥🔥🔥 КНОПКА ЗБЕРЕГТИ В SETTINGSVIEW НАЖАТА")
                        print("💊 preparation.displayName = '\(preparation.displayName)'")
                        let trimmedName = preparation.displayName.trimmingCharacters(in: .whitespaces)
                        print("💊 trimmedName.isEmpty = \(trimmedName.isEmpty)")
                        
                        if trimmedName.isEmpty {
                            print("❌ ВАЛИДАЦИЯ НЕ ПРОШЛА - название пустое!")
                            showAlert = true
                        } else {
                            print("✅ ВАЛИДАЦИЯ ПРОШЛА - вызываем savePreparation() в SettingsView")
                            savePreparation()
                            wasSaved = true // 🔧 НОВОЕ: Устанавливаем флаг сохранения
                            dismiss()
                        }
                    }
                }
            }
            .alert("Вкажіть назву препарату", isPresented: $showAlert) {
                Button("OK", role: .cancel) { }
            }
            .onAppear {
                loadStockItemConnection()
            }
        }
    }
    
    private func loadStockItemConnection() {
        // Ищем препарат на складе, связанный с этим препаратом
        selectedStockItem = adminViewModel.stockItems.first { stockItem in
            stockItem.linkedPreparationId == preparation.id
        }
        
        // 🔧 НОВОЕ: Если препарат не связан, но у него есть stockItemId, найдем по ID
        if selectedStockItem == nil && preparation.stockItemId != UUID() {
            selectedStockItem = adminViewModel.stockItems.first { stockItem in
                stockItem.id == preparation.stockItemId
            }
        }
    }
    
    private func savePreparation() {
        print("🚨🚨🚨 SettingsView.savePreparation() НАЧИНАЕТСЯ")
        print("💊 Сохраняем препарат: \(preparation.displayName)")
        
        // 🔧 ИСПРАВЛЕНО: Устанавливаем stockItemId из выбранного препарата
        if let stockItem = selectedStockItem {
            preparation.stockItemId = stockItem.id
            print("🔗 Устанавливаем связь со складом: \(stockItem.name)")
        } else {
            print("⚠️ Препарат не связан со складом")
        }
        
        // Обновляем связь на складе
        updateStockItemConnection()
        
        print("✅ SettingsView.savePreparation() ЗАВЕРШЕН")
    }
    
    private func updateStockItemConnection() {
        // Убираем старые связи с этим препаратом
        for index in adminViewModel.stockItems.indices {
            if adminViewModel.stockItems[index].linkedPreparationId == preparation.id {
                adminViewModel.stockItems[index].linkedPreparationId = nil
            }
        }
        
        // Устанавливаем новую связь
        if let stockItem = selectedStockItem,
           let stockIndex = adminViewModel.stockItems.firstIndex(where: { $0.id == stockItem.id }) {
            adminViewModel.stockItems[stockIndex].linkedPreparationId = preparation.id
        }
        
        adminViewModel.saveData()
    }
}

// MARK: - Theme Settings View
struct ThemeSettingsView: View {
    @Binding var selectedTheme: String
    let theme: SettingsView.AppTheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.indigo.opacity(0.15))
                        .frame(width: 32, height: 32)
                    Image(systemName: "paintbrush.fill")
                        .foregroundColor(.indigo)
                        .font(.system(size: 16, weight: .medium))
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Тема")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    Text("Оберіть режим оформлення додатка")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            
            VStack(spacing: 8) {
                ForEach(SettingsView.AppTheme.allCases, id: \.self) { theme in
                    Button(action: {
                        selectedTheme = theme.rawValue
                    }) {
                        HStack {
                            Image(systemName: theme.icon)
                                .foregroundColor(selectedTheme == theme.rawValue ? .blue : .gray)
                            Text(theme.displayName)
                                .foregroundColor(selectedTheme == theme.rawValue ? .blue : .primary)
                            Spacer()
                            if selectedTheme == theme.rawValue {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                }
            }
            .padding(.top, 8)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Theme Button
struct ThemeButton: View {
    let theme: SettingsView.AppTheme
    @Binding var selectedTheme: String
    
    var body: some View {
        Button(action: {
            selectedTheme = theme.rawValue
        }) {
            HStack(spacing: 12) {
                Image(systemName: theme.icon)
                    .foregroundColor(selectedTheme == theme.rawValue ? .white : .accentColor)
                    .font(.system(size: 16, weight: .medium))
                    .frame(width: 24, height: 24)
                
                Text(theme.displayName)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(selectedTheme == theme.rawValue ? .white : .primary)
                
                Spacer()
                
                if selectedTheme == theme.rawValue {
                    Image(systemName: "checkmark")
                        .foregroundColor(.white)
                        .font(.system(size: 14, weight: .semibold))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(selectedTheme == theme.rawValue ? 
                          AnyShapeStyle(LinearGradient(colors: [.indigo, .purple], startPoint: .leading, endPoint: .trailing)) : 
                          AnyShapeStyle(Color(.systemGray6)))
            )
        }
        .buttonStyle(.plain)
    }
}



// MARK: - Notification Toggle Row
struct NotificationToggleRow: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(color.opacity(0.15))
                    .frame(width: 28, height: 28)
                Image(systemName: icon)
                    .foregroundColor(color)
                    .font(.system(size: 14, weight: .medium))
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Toggle("", isOn: $isOn)
                .labelsHidden()
        }
    }
}

// MARK: - Backup Settings Content (раскрывающееся содержимое)
struct BackupSettingsContent: View {
    @ObservedObject var backupService: BackupService
    @Binding var showingBackupList: Bool
    
    var body: some View {
            VStack(spacing: 16) {
                // Автоматическое резервное копирование
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.green.opacity(0.15))
                            .frame(width: 28, height: 28)
                        Image(systemName: "clock.arrow.circlepath")
                            .foregroundColor(.green)
                            .font(.system(size: 14, weight: .medium))
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Автоматичне резервування")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.primary)
                        Text(backupService.backupFrequency.displayName)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Toggle("", isOn: Binding(
                        get: { backupService.autoBackupEnabled },
                        set: { backupService.updateAutoBackupEnabled($0) }
                    ))
                    .labelsHidden()
                }
                
                // Частота резервного копирования
                if backupService.autoBackupEnabled {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Частота резервування")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Picker("Частота", selection: Binding(
                            get: { backupService.backupFrequency },
                            set: { backupService.updateBackupFrequency($0) }
                        )) {
                            ForEach(BackupService.BackupFrequency.allCases, id: \.self) { frequency in
                                Text(frequency.displayName).tag(frequency)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }
                
                // Статистика
                    HStack {
                VStack(alignment: .leading, spacing: 4) {
                        Text("Всього резервних копій:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(backupService.backups.count)")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                        Text("Загальний розмір:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(backupService.formattedTotalSize)
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                }
                
                // Кнопки действий
            HStack(spacing: 12) {
                    Button(action: {
                        Task {
                            await backupService.createBackup(isAutomatic: false)
                        }
                    }) {
                    HStack(spacing: 6) {
                            if backupService.isBackupInProgress {
                                SwiftUI.ProgressView()
                                .scaleEffect(0.7)
                            } else {
                                Image(systemName: "plus.circle.fill")
                                .font(.system(size: 14))
                            }
                            Text(backupService.isBackupInProgress ? "Створення..." : "Створити зараз")
                            .font(.system(size: 13, weight: .medium))
                        }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.purple)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .disabled(backupService.isBackupInProgress)
                    
                Button("Керувати копіями") {
                        showingBackupList = true
                    }
                .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.purple)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.purple.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}

// MARK: - Backup List View
struct BackupListView: View {
    @ObservedObject var backupService: BackupService
    @Environment(\.dismiss) private var dismiss
    @State private var showingShareSheet = false
    @State private var shareURL: URL?
    @State private var showingFilePicker = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 8) {
                if backupService.backups.isEmpty {
                        // Улучшенное пустое состояние
                        VStack(spacing: 24) {
                            // Иллюстрация
                    VStack(spacing: 16) {
                                ZStack {
                                    Circle()
                                        .fill(Color.blue.opacity(0.1))
                                        .frame(width: 80, height: 80)
                                    
                                    Image(systemName: "doc.on.doc.fill")
                                        .font(.system(size: 32, weight: .medium))
                                        .foregroundColor(.blue)
                                }
                                
                                VStack(spacing: 8) {
                        Text("Немає резервних копій")
                                        .font(.title2)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.primary)
                        
                                    Text("Створіть першу резервну копію для збереження ваших даних")
                                        .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                                        .padding(.horizontal, 32)
                                }
                            }
                        
                            // Основные действия
                            VStack(spacing: 12) {
                                Button(action: {
                            Task {
                                await backupService.createBackup(isAutomatic: false)
                            }
                                }) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.system(size: 16, weight: .medium))
                                        Text("Створити резервну копію")
                                            .fontWeight(.medium)
                                    }
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.blue)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                        .disabled(backupService.isBackupInProgress)
                                
                                Button(action: {
                                    showingFilePicker = true
                                }) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "square.and.arrow.down")
                                            .font(.system(size: 16, weight: .medium))
                                        Text("Імпортувати з файлу")
                                            .fontWeight(.medium)
                                    }
                                    .foregroundColor(.blue)
                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.blue.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                            }
                            .padding(.horizontal, 32)
                            
                            // Информационные карточки
                            VStack(spacing: 12) {
                                InfoCard(
                                    icon: "shield.fill",
                                    title: "Автоматическое резервирование",
                                    description: "Создается каждые 3 дня автоматически",
                                    color: .green
                                )
                                
                                InfoCard(
                                    icon: "icloud.fill",
                                    title: "Облачное хранение",
                                    description: "Экспортируйте в Files или iCloud Drive",
                                    color: .blue
                                )
                                
                                InfoCard(
                                    icon: "paperplane.fill",
                                    title: "Безопасное sharing",
                                    description: "Отправляйте через любые мессенджеры",
                                    color: .purple
                                )
                            }
                            .padding(.horizontal, 24)
                        }
                    .padding(.top, 40)
                        .padding(.bottom, 20)
                } else {
                        // Заголовок со статистикой
                        VStack(spacing: 16) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Всего резервных копий: \(backupService.backups.count)")
                                        .font(.headline)
                                        .foregroundColor(.primary)
                                    
                                    if let lastBackup = backupService.lastBackupDate {
                                        Text("Последняя: \(lastBackup, formatter: relativeDateFormatter)")
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                
                                Spacer()
                                
                                // Индикатор создания бэкапа
                                if backupService.isBackupInProgress {
                                    HStack(spacing: 8) {
                                        SwiftUI.ProgressView()
                                            .scaleEffect(0.8)
                                        Text("Створення...")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 16)
                            
                            Divider()
                                .padding(.horizontal, 16)
                        }
                        
                        // Список бэкапов
                    ForEach(backupService.backups) { backup in
                        BackupRowView(
                            backup: backup,
                            onRestore: {
                                Task {
                                    await backupService.restoreBackup(backup)
                                }
                            },
                            onShare: {
                                if let url = backupService.exportBackup(backup) {
                                    shareURL = url
                                    showingShareSheet = true
                                }
                            },
                            onDelete: {
                                backupService.deleteBackup(backup)
                            }
                        )
                    }
                        
                        // Нижний отступ
                        Spacer()
                            .frame(height: 20)
                }
            }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Резервні копії")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Закрити") {
                        dismiss()
                    }
                    .font(.body)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: {
                        Task {
                            await backupService.createBackup(isAutomatic: false)
                        }
                        }) {
                            Label("Створити резервну копію", systemImage: "plus.circle")
                    }
                    .disabled(backupService.isBackupInProgress)
                        
                        Divider()
                        
                        Button(action: {
                            showingFilePicker = true
                        }) {
                            Label("Імпортувати з файлу", systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 18, weight: .medium))
                    }
                }
            }
        }
        .sheet(isPresented: $showingShareSheet) {
            if let url = shareURL {
                ShareSheet(activityItems: [url])
            }
        }
        .sheet(isPresented: $showingFilePicker) {
            DocumentPicker(onDocumentPicked: { url in
                Task {
                    let success = await backupService.importBackup(from: url)
                    if success {
                        print("✅ Резервна копія успішно імпортована")
                    } else {
                        print("❌ Помилка імпорту резервної копії")
                    }
                }
            })
        }
    }
    
    private var relativeDateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        return formatter
    }
}

// MARK: - Info Card
struct InfoCard: View {
    let icon: String
    let title: String
    let description: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(color.opacity(0.15))
                    .frame(width: 40, height: 40)
                
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(color)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            
            Spacer()
        }
        .padding(12)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: - Backup Row View
struct BackupRowView: View {
    let backup: BackupMetadata
    let onRestore: () -> Void
    let onShare: () -> Void
    let onDelete: () -> Void
    
    @State private var showingConfirmation = false
    @State private var showingExportOptions = false
    @State private var showingShareSheet = false
    @State private var shareItems: [Any] = []
    @State private var showingDeleteConfirmation = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Основная карточка
            VStack(alignment: .leading, spacing: 12) {
                // Заголовок с типом бэкапа
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Image(systemName: "doc.fill")
                                .foregroundColor(.blue)
                                .font(.system(size: 16, weight: .medium))
                            
                    Text(backup.formattedDate)
                        .font(.headline)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)
                        }
                        
                        // Специальное описание для страховочных копий
                        if backup.fileName.hasPrefix("SAFETY_") {
                            Text("Автоматично створено перед імпортом")
                                .font(.caption)
                                .foregroundColor(.orange)
                                .italic()
                        }
                        
                        HStack(spacing: 12) {
                            Label("\(backup.recordCount) записів", systemImage: "list.bullet")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Label(backup.formattedSize, systemImage: "externaldrive")
                                .font(.caption)
                        .foregroundColor(.secondary)
                        }
                }
                
                Spacer()
                
                    // Бейдж типа бэкапа
                    HStack(spacing: 4) {
                        if backup.fileName.hasPrefix("SAFETY_") {
                            // Страховочная копия
                            Image(systemName: "shield.fill")
                                .font(.caption2)
                            Text("Страховка")
                        } else if backup.isAutomatic {
                            Image(systemName: "clock.fill")
                                .font(.caption2)
                    Text("Авто")
                        } else {
                            Image(systemName: "hand.tap.fill")
                                .font(.caption2)
                            Text("Ручний")
                        }
                    }
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                    .background(
                        backup.fileName.hasPrefix("SAFETY_") ? Color.orange.opacity(0.15) :
                        (backup.isAutomatic ? Color.blue.opacity(0.15) : Color.green.opacity(0.15))
                    )
                    .foregroundColor(
                        backup.fileName.hasPrefix("SAFETY_") ? .orange :
                        (backup.isAutomatic ? .blue : .green)
                    )
                        .clipShape(Capsule())
                }
                
                // Детальная информация (если есть данные)
                if backup.recordCount > 0 {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Содержимое резервной копии:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                BackupContentChip(icon: "person.2.fill", label: "Клиенты", color: .blue)
                                BackupContentChip(icon: "calendar", label: "Записи", color: .green)
                                BackupContentChip(icon: "cube.box", label: "Товары", color: .orange)
                                BackupContentChip(icon: "scissors", label: "Процедуры", color: .purple)
                            }
                            .padding(.horizontal, 2)
                        }
                    }
                }
                
                Divider()
                
                // Основные действия
            HStack(spacing: 16) {
                    // Главное действие - Восстановить
                    Button(action: {
                    showingConfirmation = true
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.clockwise")
                .font(.system(size: 14, weight: .medium))
                            Text("Відновити")
                .font(.system(size: 14, weight: .medium))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.blue)
                        .clipShape(Capsule())
                    }
                
                Spacer()
                
                    // Вспомогательные действия
                    HStack(spacing: 12) {
                        // Экспорт
                        Button(action: {
                            showingExportOptions = true
                        }) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.blue)
                                .frame(width: 32, height: 32)
                                .background(Color.blue.opacity(0.1))
                                .clipShape(Circle())
                        }
                        
                        // Поделиться
                        Button(action: onShare) {
                            Image(systemName: "paperplane.fill")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.green)
                                .frame(width: 32, height: 32)
                                .background(Color.green.opacity(0.1))
                                .clipShape(Circle())
                        }
                        
                        // Удалить (менее заметно)
                        Button(action: {
                            showingDeleteConfirmation = true
                        }) {
                            Image(systemName: "trash")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.red.opacity(0.7))
                                .frame(width: 32, height: 32)
                                .background(Color.red.opacity(0.1))
                                .clipShape(Circle())
            }
        }
                }
            }
            .padding(16)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .confirmationDialog("Відновити дані з резервної копії?", isPresented: $showingConfirmation) {
            Button("Відновити", role: .destructive) {
                onRestore()
            }
            Button("Скасувати", role: .cancel) { }
        } message: {
            Text("⚠️ Поточні дані будуть замінені даними з резервної копії від \(backup.formattedDate).\n\n🛡️ Перед відновленням автоматично буде створена страховочна копія поточних даних.\n\nЦю дію неможливо скасувати.")
        }
        .confirmationDialog("Видалити резервну копію?", isPresented: $showingDeleteConfirmation) {
            Button("Видалити", role: .destructive) {
                onDelete()
            }
            Button("Скасувати", role: .cancel) { }
        } message: {
            Text("Резервна копія від \(backup.formattedDate) буде видалена назавжди.")
        }
        .confirmationDialog("Варіанти експорту", isPresented: $showingExportOptions) {
            Button("📁 Зберегти в Files") {
                exportToFiles()
            }
            Button("☁️ Зберегти в iCloud") {
                exportToiCloud()
            }
            Button("📝 Створити опис") {
                exportSummary()
            }
            Button("Скасувати", role: .cancel) { }
        } message: {
            Text("Виберіть спосіб експорту резервної копії")
        }
        .sheet(isPresented: $showingShareSheet) {
            ShareSheet(activityItems: shareItems)
        }
    }
    
    private func exportToFiles() {
        if let url = BackupService.shared.exportToFilesApp(backup) {
            shareItems = [url]
            showingShareSheet = true
        }
    }
    
    private func exportToiCloud() {
        if let url = BackupService.shared.exportToCloudStorage(backup) {
            shareItems = [url]
            showingShareSheet = true
        }
    }
    
    private func exportSummary() {
        let summary = BackupService.shared.createSummaryText(backup)
        shareItems = [summary]
        showingShareSheet = true
    }
}

// MARK: - Backup Content Chip
struct BackupContentChip: View {
    let icon: String
    let label: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2)
            Text(label)
                .font(.caption2)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(color.opacity(0.15))
        .foregroundColor(color)
        .clipShape(Capsule())
    }
}

// MARK: - Document Picker
struct DocumentPicker: UIViewControllerRepresentable {
    let onDocumentPicked: (URL) -> Void
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.json])
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: DocumentPicker
        
        init(_ parent: DocumentPicker) {
            self.parent = parent
        }
        
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            
            // Запрашиваем доступ к security-scoped resource
            let didStartAccessing = url.startAccessingSecurityScopedResource()
            
            defer {
                // Освобождаем доступ когда закончим
                if didStartAccessing {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            
            // Создаем временную копию файла в Documents для работы с ним
            do {
                let fileManager = FileManager.default
                let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
                let tempURL = documentsURL.appendingPathComponent("temp_\(url.lastPathComponent)")
                
                // Удаляем временный файл если существует
                if fileManager.fileExists(atPath: tempURL.path) {
                    try fileManager.removeItem(at: tempURL)
                }
                
                // Копируем файл во временную директорию
                try fileManager.copyItem(at: url, to: tempURL)
                
                print("📂 Файл скопирован во временную директорию: \(tempURL.path)")
                
                // Передаем временный URL для обработки
                parent.onDocumentPicked(tempURL)
                
                // Удаляем временный файл через 30 секунд
                DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
                    try? fileManager.removeItem(at: tempURL)
                    print("🗑️ Временный файл удален: \(tempURL.path)")
                }
                
            } catch {
                print("❌ Ошибка копирования файла: \(error)")
                
                // Если копирование не удалось, пробуем работать с оригинальным URL
                parent.onDocumentPicked(url)
            }
        }
        
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            print("📋 Выбор документа отменен")
        }
    }
}

// MARK: - Share Sheet
struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Settings Components

struct SettingsSection<Content: View>: View {
    let title: String
    let icon: String
    let content: Content
    
    init(title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Заголовок секции
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.primary)
                
                Text(title)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, 16)
            
            // Содержимое секции с увеличенными отступами
            VStack(spacing: 0) {
                content
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
                     .background(AppTheme.Colors.secondaryBackground)
            .cornerRadius(12)
            .padding(.horizontal, 16)
        }
    }
}

struct SettingsRow<Content: View>: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let content: Content
    
    @State private var isExpanded = false
    
    init(icon: String, title: String, subtitle: String, color: Color, @ViewBuilder content: () -> Content) {
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.color = color
        self.content = content()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Основная строка
            Button(action: { 
                withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                    isExpanded.toggle()
                }
            }) {
                HStack(spacing: 12) {
                    // Иконка
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(color.opacity(0.15))
                            .frame(width: 32, height: 32)
                        
                        Image(systemName: icon)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(color)
                    }
                    
                    // Текст
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.primary)
                        
                        Text(subtitle)
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    // Стрелка
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 8)
                .background(Color.clear)
            }
            .buttonStyle(.plain)
            
            // Расширенное содержимое
            if isExpanded {
                VStack(spacing: 0) {
                    Divider()
                        .padding(.horizontal, 4)
                    
                    content
                        .padding(.horizontal, 4)
                        .padding(.vertical, 8)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

struct SettingsNavigationRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                // Иконка
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color.opacity(0.15))
                        .frame(width: 32, height: 32)
                    
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(color)
                }
                
                // Текст
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.primary)
                    
                    Text(subtitle)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Стрелка
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}

struct ThemeOptionRow: View {
    let theme: SettingsView.AppTheme
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                // Иконка темы
                Image(systemName: theme.icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(isSelected ? .blue : .secondary)
                    .frame(width: 24)
                
                // Название темы
                Text(theme.displayName)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(isSelected ? .blue : .primary)
                
                Spacer()
                
                // Чекмарк
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.blue)
                }
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 6)
            .background(isSelected ? Color.blue.opacity(0.1) : Color.clear)
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
}

struct NotificationSettingsView: View {
    @Binding var notificationsEnabled: Bool
    @Binding var appointmentReminderEnabled: Bool
    @Binding var appointmentReminderTime: Int
    @Binding var stockAlertsEnabled: Bool
    @Binding var birthdayNotificationsEnabled: Bool
    @Binding var dailyReportsEnabled: Bool
    @Binding var dailyReportsTime: String
    
    var body: some View {
        VStack(spacing: 16) {
            // Главный переключатель
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Увімкнути сповіщення")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.primary)
                    
                    Text("Загальне керування сповіщеннями")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Toggle("", isOn: $notificationsEnabled)
                    .labelsHidden()
            }
            
            if notificationsEnabled {
                VStack(spacing: 12) {
                    Divider()
                    
                    // Напоминания о записях
                    VStack(spacing: 8) {
                        HStack {
                            Image(systemName: "calendar")
                                .foregroundColor(.blue)
                                .frame(width: 20)
                            
                            Text("Нагадування про записи")
                                .font(.system(size: 15, weight: .medium))
                            
                            Spacer()
                            
                            Toggle("", isOn: $appointmentReminderEnabled)
                                .labelsHidden()
                        }
                        
                        if appointmentReminderEnabled {
                            HStack {
                                Text("За")
                                    .font(.system(size: 14))
                                    .foregroundColor(.secondary)
                                
                                Menu("\(appointmentReminderTime) хв.") {
                                    Button("15 хв.") { appointmentReminderTime = 15 }
                                    Button("30 хв.") { appointmentReminderTime = 30 }
                                    Button("60 хв.") { appointmentReminderTime = 60 }
                                    Button("2 год.") { appointmentReminderTime = 120 }
                                }
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.blue)
                                
                                Text("до запису")
                                    .font(.system(size: 14))
                                    .foregroundColor(.secondary)
                                
                                Spacer()
                            }
                            .padding(.leading, 32)
                        }
                    }
                    
                    Divider()
                    
                    // Уведомления о складе
                    HStack {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundColor(.orange)
                            .frame(width: 20)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Сигнали про склад")
                                .font(.system(size: 15, weight: .medium))
                            
                            Text("Коли товар закінчується")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Toggle("", isOn: $stockAlertsEnabled)
                            .labelsHidden()
                    }
                    
                    Divider()
                    
                    // Дни рождения
                    HStack {
                        Image(systemName: "gift")
                            .foregroundColor(.pink)
                            .frame(width: 20)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Дні народження")
                                .font(.system(size: 15, weight: .medium))
                            
                            Text("Нагадування про ДН клієнтів")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Toggle("", isOn: $birthdayNotificationsEnabled)
                            .labelsHidden()
                    }
                    
                    Divider()
                    
                    // Ежедневные отчеты
                    VStack(spacing: 8) {
                        HStack {
                            Image(systemName: "chart.bar")
                                .foregroundColor(.green)
                                .frame(width: 20)
                            
                            Text("Щоденні звіти")
                                .font(.system(size: 15, weight: .medium))
                            
                            Spacer()
                            
                            Toggle("", isOn: $dailyReportsEnabled)
                                .labelsHidden()
                        }
                        
                        if dailyReportsEnabled {
                            HStack {
                                Text("Час звіту")
                                    .font(.system(size: 14))
                                    .foregroundColor(.secondary)
                                
                                Menu(dailyReportsTime) {
                                    Button("22:00") { dailyReportsTime = "22:00" }
                                    Button("23:00") { dailyReportsTime = "23:00" }
                                    Button("00:00") { dailyReportsTime = "00:00" }
                                }
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.blue)
                                
                                Spacer()
                            }
                            .padding(.leading, 32)
                        }
                    }
                }
            }
        }
    }
}

struct AppInfoView: View {
    var body: some View {
        VStack(spacing: 16) {
            // Иконка приложения
            VStack(spacing: 8) {
                Image(systemName: "scissors")
                    .font(.system(size: 48, weight: .medium))
                    .foregroundColor(.blue)
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                
                Text("Gumirova")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Text("Додаток для косметолога")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Divider()
            
            // Информация о версии
            VStack(spacing: 8) {
                SettingsInfoRow(
                    label: "Версія",
                    value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
                )
                
                SettingsInfoRow(
                    label: "Збірка",
                    value: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
                )
                
                SettingsInfoRow(
                    label: "Режим",
                    value: "Локальний"
                )
            }
            
            Divider()
            
            // Описание
            VStack(spacing: 8) {
                Text("Про додаток")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Text("Професійний інструмент для управління косметологічною практикою. Веде облік клієнтів, записів, процедур та складу.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

struct SettingsInfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 15))
                .foregroundColor(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.primary)
        }
    }
}

// MARK: - Navigation Views (placeholders)

struct ProcedureSettingsView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ProcedureCategoriesScreen()
                .navigationTitle("Категорії процедур")
                .navigationBarTitleDisplayMode(.large)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Закрити") {
                            dismiss()
                        }
                    }
                    
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(action: {
                            NotificationCenter.default.post(name: Notification.Name("AddProcedureCategory"), object: nil)
                        }) {
                            Image(systemName: "plus")
                        }
                    }
                }
        }
    }
}

struct CabinetSettingsView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ZoneListScreen()
                .navigationTitle("Кабінети")
                .navigationBarTitleDisplayMode(.large)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Закрити") {
                            dismiss()
                        }
                    }
                }
        }
    }
}

struct DataManagementView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Информация о данных
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Інформація про дані")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Text(adminViewModel.getDataSummary())
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    
                    // Действия
                    VStack(spacing: 16) {
                        Button(action: {
                            adminViewModel.createManualBackup()
                        }) {
                            HStack {
                                Image(systemName: "doc.on.clipboard")
                                    .font(.system(size: 18, weight: .medium))
                                Text("Створити резервну копію")
                                    .font(.system(size: 16, weight: .medium))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(12)
                        }
                        
                        Button(action: {
                            adminViewModel.clearOldDataAndStartFresh()
                        }) {
                            HStack {
                                Image(systemName: "trash")
                                    .font(.system(size: 18, weight: .medium))
                                Text("Очистити всі дані")
                                    .font(.system(size: 16, weight: .medium))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.red)
                            .cornerRadius(12)
                        }
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                }
                .padding()
            }
            .navigationTitle("Управління даними")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Закрити") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ZoneDetailView: View {
    @State var zone: Zone
    @State private var showingEdit = false
    let onSave: (Zone) -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Зона: \(zone.name)")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Адреса: \(zone.address)")
                    .font(.body)
                    .foregroundColor(.secondary)
                
                Button("Редагувати зону") {
                    showingEdit = true
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .sheet(isPresented: $showingEdit) {
            ZoneEditView(zone: zone, isNew: false)
        }
        .onChange(of: zone) {
            onSave(zone)
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(AdminViewModel())
} 