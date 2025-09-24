import SwiftUI

enum InventoryFilter: String, CaseIterable {
    case all = "Всього препаратів"
    case inStock = "В наявності"
    case lowStock = "Закінчуються"
    
    var icon: String {
        switch self {
        case .all: return "pills.fill"
        case .inStock: return "checkmark.circle.fill"
        case .lowStock: return "exclamationmark.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .all: return .blue
        case .inStock: return .green
        case .lowStock: return .orange
        }
    }
    
    var shortTitle: String {
        switch self {
        case .all: return "Всього"
        case .inStock: return "В наявності"
        case .lowStock: return "Закінчуються"
        }
    }
}

struct ProcedureInventoryView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var showingAddStockItem = false
    @State private var selectedStockItem: StockItem?
    @State private var showingDetailView = false
    @State private var searchText = ""
    @State private var selectedFilter: InventoryFilter = .all
    @State private var navigateToSettings = false
    
    var filteredStockItems: [StockItem] {
        let activeItems = adminViewModel.stockItems.filter { $0.isActive }
        
        var filteredItems: [StockItem]
        
        switch selectedFilter {
        case .all:
            filteredItems = activeItems
        case .inStock:
            filteredItems = activeItems.filter { $0.currentStock > 0 }
        case .lowStock:
            filteredItems = activeItems.filter { $0.isLowStock }
        }
        
        if searchText.isEmpty {
            // Сортировка по алфавиту
            return filteredItems.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        } else {
            // Фильтрация по поиску и сортировка
            return filteredItems.filter { stockItem in
                stockItem.name.localizedCaseInsensitiveContains(searchText)
            }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                VStack(spacing: 0) {
                    headerSection
                    
                    if filteredStockItems.isEmpty {
                        EmptyStateView(
                            systemImage: "pills",
                            title: "Немає препаратів",
                            message: "Додайте перший препарат для управління складом",
                            buttonTitle: "Додати препарат"
                        ) {
                            showingAddStockItem = true
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 32)
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0, pinnedViews: []) {
                                ForEach(filteredStockItems, id: \.id) { stockItem in
                                    InventoryItemRow(stockItem: stockItem) {
                                        selectedStockItem = stockItem
                                        showingDetailView = true
                                    }
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 10)
                                    
                                    if stockItem.id != lastFilteredStockItemId {
                                        Divider()
                                            .padding(.leading, 52)
                                            .padding(.trailing, 20)
                                    }
                                }
                            }
                            .padding(.top, 4)
                            .padding(.bottom, 100)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(UIColor.systemGroupedBackground))
                
                // Плавающая кнопка добавления
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button(action: {
                            showingAddStockItem = true
                        }) {
                            Circle()
                                .fill(AppTheme.Colors.primary)
                                .frame(width: 56, height: 56)
                                .shadow(color: AppTheme.Colors.primary.opacity(0.35), radius: 12, x: 0, y: 6)
                                .overlay(
                                    Image(systemName: "plus")
                                        .font(.system(size: 24, weight: .semibold))
                                        .foregroundColor(.white)
                                )
                        }
                        .padding(.trailing, 28)
                        .padding(.bottom, 28)
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .searchable(text: $searchText, prompt: "Пошук препаратів")
        }
        .sheet(isPresented: $showingAddStockItem) {
            AddStockItemView(
                stockItem: nil,
                isPresented: $showingAddStockItem
            )
                .environmentObject(adminViewModel)
        }
        .sheet(item: $selectedStockItem) { stockItem in
            StockItemDetailView(stockItem: stockItem)
                .environmentObject(adminViewModel)
        }
        .onAppear {
            loadInventoryData()
            }
        .alert("Налаштування цін", isPresented: $adminViewModel.showPriceSettingReminder) {
            Button("Перейти в профіль") {
                // Последовательно активируем флаги навигации до розділу Услуги
                print("DEBUG: Устанавливаем флаги навигации")
                adminViewModel.shouldNavigateToProfile = true

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    adminViewModel.shouldSwitchToProfileTab = true
                }

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    adminViewModel.shouldShowProcedureSettings = true
                }
            }
            Button("Пізніше", role: .cancel) { }
        } message: {
            Text("Препарат створено! Перейдіть у Профіль → Услуги, щоб встановити продажні ціни для кожної зони.")
        }
        }
    
    // MARK: - Header & Metrics
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Склад препаратів")
                    .font(AppTheme.Typography.title2)
                    .foregroundColor(AppTheme.Colors.primaryText)
                Text("Активних позицій: \(totalActiveItems)")
                    .font(AppTheme.Typography.subheadline)
                    .foregroundColor(AppTheme.Colors.secondaryText)
            }

            filterSegment
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.xl, style: .continuous)
                .fill(Color(UIColor.systemBackground))
                .shadow(color: AppTheme.Shadow.light, radius: 18, x: 0, y: 8)
        )
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private var totalActiveItems: Int {
        adminViewModel.stockItems.filter { $0.isActive }.count
    }

    private func count(for filter: InventoryFilter) -> Int {
        switch filter {
        case .all:
            return totalActiveItems
        case .inStock:
            return adminViewModel.stockItems.filter { $0.isActive && $0.currentStock > 0 }.count
        case .lowStock:
            return adminViewModel.stockItems.filter {
                $0.isActive && $0.currentStock > 0 && $0.currentStock <= $0.minStock
            }.count
        }
    }
    
    private var lastFilteredStockItemId: UUID? {
        filteredStockItems.last?.id
    }

    private var filterSegment: some View {
        HStack(spacing: 0) {
            ForEach(InventoryFilter.allCases, id: \.self) { filter in
                let isSelected = selectedFilter == filter
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                        selectedFilter = filter
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(filter.shortTitle)
                            .font(.system(size: 14, weight: .medium))
                            .lineLimit(1)
                        Text("\(count(for: filter))")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(isSelected ? AppTheme.Colors.primaryText : AppTheme.Colors.secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 6)
                    .foregroundColor(isSelected ? AppTheme.Colors.primaryText : AppTheme.Colors.secondaryText)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isSelected ? Color.white : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            Capsule(style: .continuous)
                .fill(Color(UIColor.systemGray5))
        )
    }
    
    private func loadInventoryData() {
        // Загружаем данные при появлении
        // adminViewModel уже загружает данные при инициализации
        NSLog("🔄 ProcedureInventoryView: Загружаем данные склада")
    }
}

struct InventoryItemRow: View {
    let stockItem: StockItem
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Иконка препарата
                Circle()
                    .fill(stockStatusColor)
                    .frame(width: 12, height: 12)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(stockItem.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                        Text("\(stockItem.currentStock) \(stockItem.unitType.displayName)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(stockItem.stockStatusText)
                        .font(.caption)
                        .foregroundColor(stockStatusColor)
                        .fontWeight(.medium)
                    
                    if let expiryDate = stockItem.expiryDate {
                        Text(DateFormatter.inventoryDateFormatter.string(from: expiryDate))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var stockStatusColor: Color {
        if stockItem.isExpired { return .red }
        if stockItem.isLowStock { return .orange }
        return .green
    }
}

// MARK: - Stock Item Detail View
struct StockItemDetailView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showEdit = false
    @State private var showAddIncoming = false
    @State private var showAdjustStock = false
    @State private var showHistory = false
    @State private var showDeleteAlert = false
    
    let stockItem: StockItem
    
    var transactions: [StockTransaction] {
        adminViewModel.stockTransactions.filter { $0.stockItemId == stockItem.id }
            .sorted { $0.createdAt > $1.createdAt }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Заголовок
                    VStack(alignment: .leading, spacing: 8) {
                        Text(stockItem.name)
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Text("Препарат для услуг")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Divider()
                    
                    // Основная информация
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Основна інформація")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        VStack(spacing: 12) {
                            DetailRow(title: "Тип одиниць", value: stockItem.unitType.displayName)
                            
                            // 🔥 УПРОЩЕНО: показываем "Одиниць в упаковці" только если значение > 1
                            if stockItem.unitsInPackage > 1 {
                                let volumeLabel = stockItem.unitType == .units ? "Одиниць в упаковці" : 
                                                 stockItem.unitType == .bottles ? "Об'єм флакона" :
                                                 stockItem.unitType == .syringes ? "Об'єм шприца" : "Об'єм упаковки"
                                let volumeUnit = stockItem.unitType == .units ? "од." : "мл"
                                DetailRow(title: volumeLabel, value: "\(stockItem.unitsInPackage) \(volumeUnit)")
                            }
                            
                            DetailRow(title: "Постачальник", value: stockItem.supplier.isEmpty ? "Не вказано" : stockItem.supplier)
                        }
                    }
                    
                    Divider()
                    
                    // Залишки
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Залишки")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        VStack(spacing: 12) {
                            HStack {
                                Text("Поточний залишок")
                                    .foregroundColor(.secondary)
                                Spacer()
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(stockStatusColor)
                                        .frame(width: 8, height: 8)
                                    Text("\(stockItem.currentStock) \(stockItem.unitType.displayName)")
                                        .fontWeight(.medium)
                                        .foregroundColor(stockStatusColor)
                                }
                            }
                            
                            DetailRow(title: "Мінімальний залишок", value: "\(stockItem.minStock) \(stockItem.unitType.displayName)")
                            DetailRow(title: "Статус", value: stockItem.stockStatusText)
                        }
                    }
                    
                    Divider()
                    
                    // Фінансова інформація
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Фінансова інформація")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        VStack(spacing: 12) {
                            DetailRow(title: "Закупочна ціна", value: "₴\(String(format: "%.2f", stockItem.purchasePrice))")
                            
                            // 🔥 УДАЛЕНО: Все поля ценообразования - больше не используются
                            // - Тип ціноутворення  
                            // - Ціна продажу за одиницю
                            // - Прибуток з одиниці
                            // - Маржа
                            
                            DetailRow(title: "Вартість залишків", value: "₴\(String(format: "%.2f", Double(stockItem.currentStock) * stockItem.purchasePrice))")
                        }
                    }
                    
                    if let expiryDate = stockItem.expiryDate {
                        Divider()
                        
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Термін придатності")
                                .font(.headline)
                                .fontWeight(.semibold)
                            
                            HStack {
                                Text("Діє до")
                                    .foregroundColor(.secondary)
                                Spacer()
                                VStack(alignment: .trailing) {
                                    Text(DateFormatter.inventoryDateFormatter.string(from: expiryDate))
                                        .fontWeight(.medium)
                                    
                                    if stockItem.isExpired {
                                        Text("Прострочено")
                                            .font(.caption)
                                            .foregroundColor(.red)
                                    } else {
                                        let daysLeft = Calendar.current.dateComponents([.day], from: Date(), to: expiryDate).day ?? 0
                                        Text("\(daysLeft) днів")
                                            .font(.caption)
                                            .foregroundColor(daysLeft < 30 ? .orange : .green)
                                    }
                                }
                            }
                        }
                    }
                    
                    Divider()
                    
                    // Кнопки действий
                    VStack(spacing: 12) {
                        // Первый ряд кнопок
                        HStack(spacing: 12) {
                            Button(action: {
                                showAddIncoming = true
                            }) {
                                Label("Поступлення", systemImage: "plus.circle.fill")
                                    .frame(maxWidth: .infinity)
                                    .foregroundColor(.white)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.green)
                            
                            Button(action: {
                                showAdjustStock = true
                            }) {
                                Label("Корекція", systemImage: "slider.horizontal.3")
                                    .frame(maxWidth: .infinity)
                                    .foregroundColor(.white)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.blue)
                        }
                        
                        // Второй ряд кнопок
                        HStack(spacing: 12) {
                            Button(action: {
                                showHistory = true
                            }) {
                                Label("Історія", systemImage: "clock.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            
                            Button(action: {
                                showEdit = true
                            }) {
                                Label("Редагувати", systemImage: "pencil")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
        }
        
                        // Кнопка удаления
                        Button(role: .destructive, action: {
                            showDeleteAlert = true
                        }) {
                            Label("Видалити препарат", systemImage: "trash")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                    }
                    .padding(.top, 8)
                }
                .padding()
            }
            .navigationTitle("Деталі препарату")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Закрити") {
                        dismiss()
                    }
                }
            }
            .alert("Видалити препарат?", isPresented: $showDeleteAlert) {
                Button("Видалити", role: .destructive) {
                    adminViewModel.deleteStockItem(stockItem)
                    dismiss()
                }
                Button("Скасувати", role: .cancel) { }
            } message: {
                Text("Цю дію неможливо скасувати. Історія руху збережеться для довідки.")
            }
        }
    }

    private var stockStatusColor: Color {
        if stockItem.isExpired { return .red }
        if stockItem.isLowStock { return .orange }
        return .green
    }
}

// MARK: - Stock History View
struct StockHistoryView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @Environment(\.dismiss) private var dismiss
    
    let stockItem: StockItem
    
    var transactions: [StockTransaction] {
        adminViewModel.stockTransactions.filter { $0.stockItemId == stockItem.id }
            .sorted { $0.createdAt > $1.createdAt }
    }
    
    var body: some View {
        NavigationView {
            List {
                if transactions.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "clock")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        
                        Text("Немає історії")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Рух товару буде відображатися тут")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .listRowSeparator(.hidden)
                } else {
                    ForEach(transactions, id: \.id) { transaction in
                        TransactionRow(transaction: transaction)
            }
        }
            }
            .navigationTitle("Історія руху")
            .navigationBarTitleDisplayMode(.inline)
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

// MARK: - Support Views

// MARK: - Add Stock Item View
struct AddStockItemView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    
    let stockItem: StockItem?
    @Binding var isPresented: Bool
    
    // Состояние формы
    @State private var name = ""
    @State private var unitType: StockUnitType = .units
    @State private var supplier: String = ""
    @State private var hasExpiryDate: Bool = false
    @State private var expiryDate: Date = Date()
    @State private var selectedProcedureCategories: Set<UUID> = []
    
    // Динамические поля в зависимости от типа единиц
    @State private var quantityUnits: Int = 300 // для типа "единиць"
    @State private var pricePerUnit: Double = 19.0 // цена за единицу
    
    @State private var quantityPieces: Int = 1 // для типа "штук"
    @State private var unitsInPackage: Int = 500 // единиц в упаковке
    @State private var pricePerPiece: Double = 0.0 // цена за штуку
    
    // Вычисляемые свойства
    var totalCost: Double {
        if unitType == .units {
            return Double(quantityUnits) * pricePerUnit
        } else {
            return Double(quantityPieces) * pricePerPiece
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                // ОСНОВНАЯ ИНФОРМАЦИЯ
                Section("Основна інформація") {
                    TextField("Назва препарату", text: $name)
                        .textInputAutocapitalization(.words)
                    
                    Picker("Тип одиниць", selection: $unitType) {
                        ForEach(StockUnitType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: unitType) { oldValue, newValue in
                        // Сброс значений при изменении типа
                        if newValue == .units {
                            quantityUnits = 300
                            pricePerUnit = 19.0
                        } else {
                            quantityPieces = 1
                            unitsInPackage = 500
                            pricePerPiece = 0.0
                        }
                    }
                    
                    TextField("Постачальник", text: $supplier)
                        .textInputAutocapitalization(.words)
                }
                
                // ФИНАНСОВАЯ ИНФОРМАЦИЯ - динамическая
                Section("Фінансова інформація") {
                    if unitType == .units {
                        // Для единиц (Dysport, Botox) - упрощенный интерфейс
                    HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Кількість одиниць")
                                    .font(.subheadline)
                                Text("Скільки одиниць купуєте")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        Spacer()
                            TextField("Кількість", value: $quantityUnits, format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                                .frame(width: 100)
                                .multilineTextAlignment(.trailing)
                        }
                        
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Ціна за одиницю")
                                    .font(.subheadline)
                                Text("Закупочна ціна")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            TextField("Ціна", value: $pricePerUnit, format: .currency(code: "UAH"))
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 100)
                                .multilineTextAlignment(.trailing)
                        }
                        
                        // Общая стоимость
                    HStack {
                            Text("Загальна вартість")
                                .font(.subheadline)
                                .fontWeight(.medium)
                        Spacer()
                            Text(totalCost.formatted(.currency(code: "UAH")))
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)
                        }
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                    } else {
                        // Для штук, флаконов, шприцов (кремы, филеры в упаковках)
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(getQuantityLabel(for: unitType))
                                    .font(.subheadline)
                                Text(getQuantityHint(for: unitType))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            TextField("Кількість", value: $quantityPieces, format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                                .frame(width: 100)
                                .multilineTextAlignment(.trailing)
                    }
                    
                    HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(getVolumeLabel(for: unitType))
                                    .font(.subheadline)
                                Text(getVolumeHint(for: unitType))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        Spacer()
                            TextField("Об'єм", value: $unitsInPackage, format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                                .frame(width: 100)
                                .multilineTextAlignment(.trailing)
                }
                
                    HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(getPriceLabel(for: unitType))
                                    .font(.subheadline)
                                Text(getPriceHint(for: unitType))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        Spacer()
                            TextField("Ціна", value: $pricePerPiece, format: .currency(code: "UAH"))
                            .keyboardType(.decimalPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 100)
                                .multilineTextAlignment(.trailing)
                        }
                        
                        // Общая стоимость
                        HStack {
                            Text("Загальна вартість")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Spacer()
                            Text(totalCost.formatted(.currency(code: "UAH")))
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)
                        }
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                        
                        // Подсказка для единиц в упаковке
                        Text(getInfoText(for: unitType))
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
                
                // СРОК ГОДНОСТИ
                Section("Термін придатності") {
                    Toggle("Має термін придатності", isOn: $hasExpiryDate)
                    
                    if hasExpiryDate {
                        DatePicker("Термін придатності", selection: $expiryDate, displayedComponents: .date)
                    }
                }
                
                // СВЯЗЬ С ПРОЦЕДУРАМИ
                if !adminViewModel.procedureCategories.filter({ $0.isActive }).isEmpty {
                    Section("Зв'язок з услугами") {
                        Text("Оберіть услуги, в яких використовується цей препарат:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        ForEach(adminViewModel.procedureCategories.filter { $0.isActive }, id: \.id) { category in
                            HStack {
                                Button(action: {
                                    if selectedProcedureCategories.contains(category.id) {
                                        selectedProcedureCategories.remove(category.id)
                                    } else {
                                        selectedProcedureCategories.insert(category.id)
                                    }
                                }) {
                                    HStack {
                                        Image(systemName: selectedProcedureCategories.contains(category.id) ? "checkmark.circle.fill" : "circle")
                                            .foregroundColor(selectedProcedureCategories.contains(category.id) ? .blue : .gray)
                                        
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(category.name)
                                                .font(.system(size: 16, weight: .medium))
                                                .foregroundColor(.primary)
                                            
                                            if !category.description.isEmpty {
                                                Text(category.description)
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                            
                                            Text("\(category.zones.count) зон")
                                                .font(.caption2)
                                                .foregroundColor(.blue)
                                        }
                                        
                                        Spacer()
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 2)
                        }
                        
                        if !selectedProcedureCategories.isEmpty {
                            Text("При створенні записів з обраними услугами буде автоматично списуватись цей препарат зі складу")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.top, 8)
                        }
                    }
                }
                
                // ИНФОРМАЦИОННАЯ СЕКЦИЯ
                Section(header: Text("Інформація")) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "info.circle")
                                .foregroundColor(.blue)
                            Text("Інформація")
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        
                        // Динамическое отображение количества
                        if unitType == .units {
                            Text("• Препарат буде створений з кількістю: \(quantityUnits) \(unitType.displayName)")
                                .foregroundColor(.blue)
                    } else {
                            Text("• " + getInfoText(for: unitType))
                                .foregroundColor(.blue)
                        }
                        
                        Text("• Для додавання нових поступлень використовуйте 'Поступления'")
                        Text("• Мінімальні залишки можна встановити пізніше")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Новий препарат")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { 
                        isPresented = false 
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") { 
                        saveStockItem()
                    }
                    .disabled(name.isEmpty || (unitType == .units && (quantityUnits <= 0 || pricePerUnit <= 0)) || (unitType != .units && (quantityPieces <= 0 || pricePerPiece <= 0)))
                    .fontWeight(.semibold)
                }
            }
        }
    }
    
    private func saveStockItem() {
        print("📦 Создание нового препарата: \(name)")
        print("🔢 Тип единиц: \(unitType.displayName)")
        
        let stockItem: StockItem
        
        if unitType == .units {
            // Для единиц (Dysport, Botox)
            stockItem = StockItem(
            name: name,
                linkedPreparationId: nil,
                unitType: unitType,
                unitsInPackage: 1, // 🔥 УПРОЩЕНО: для единиц всегда 1 (не показываем пользователю)
                currentStock: quantityUnits, // 🔥 ИСПРАВЛЕНО: используем введенное количество
                minStock: 0, // Будет настроено позже
                purchasePrice: pricePerUnit, // Цена за единицу
                // 🔥 УДАЛЕНО: pricingType и unitSellingPrice - больше не используются
                supplier: supplier,
                expiryDate: hasExpiryDate ? expiryDate : nil
            )
            print("💰 Цена за единицу: \(pricePerUnit) грн")
            print("📦 Количество единиц: \(quantityUnits)")
            print("📦 Единиц в упаковке: 1 (упрощенный режим)")
        } else {
            // Для штук (кремы, филеры в упаковках)
            let totalUnits = quantityPieces * unitsInPackage
            stockItem = StockItem(
                name: name,
                linkedPreparationId: nil,
            unitType: unitType,
            unitsInPackage: unitsInPackage,
                currentStock: totalUnits, // 🔥 ИСПРАВЛЕНО: используем общее количество единиц
                minStock: 0, // Будет настроено позже
                purchasePrice: pricePerPiece, // Цена за штуку/упаковку
                // 🔥 УДАЛЕНО: pricingType и unitSellingPrice - больше не используются
            supplier: supplier,
            expiryDate: hasExpiryDate ? expiryDate : nil
        )
            print("💰 Цена за штуку: \(pricePerPiece) грн")
            print("📦 Единиц в упаковке: \(unitsInPackage)")
            print("🔢 Общее количество единиц: \(totalUnits)")
        }
        
        print("🆔 ID препарата: \(stockItem.id)")
        print("📊 Остаток на складе: \(stockItem.currentStock)")
        adminViewModel.addStockItem(stockItem)
        
        // 🔥 ДОБАВЛЕНО: Создаем транзакцию поступления при создании препарата
        if stockItem.currentStock > 0 {
            let initialTransaction = StockTransaction(
                stockItemId: stockItem.id,
                type: .incoming,
                quantity: stockItem.currentStock,
                reason: "Початкове поступлення при створенні препарату"
            )
            adminViewModel.stockTransactions.append(initialTransaction)
            print("📈 Создана транзакция поступления: +\(stockItem.currentStock) \(stockItem.unitType.displayName)")
        }
        
        // Связываем препарат с выбранными услугами
        if !selectedProcedureCategories.isEmpty {
            print("🔗 Связываем с услугами: \(selectedProcedureCategories.count)")
            adminViewModel.linkStockItemToProcedures(stockItem.id, selectedProcedureCategories)
            
            // Показываем уведомление о настройке цен
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                adminViewModel.showPriceSettingReminder = true
            }
        }
        
        // Сохраняем все изменения
        adminViewModel.saveData()
        print("✅ Препарат и транзакция успешно созданы")
        isPresented = false
    }
    
    // MARK: - Helper functions для понятных подписей
    
    private func getQuantityLabel(for unitType: StockUnitType) -> String {
        switch unitType {
        case .pieces: return "Кількість упаковок"
        case .bottles: return "Кількість флаконів"
        case .syringes: return "Кількість шприців"
        case .units: return "Кількість одиниць" // не используется в этом контексте
        }
    }
    
    private func getQuantityHint(for unitType: StockUnitType) -> String {
        switch unitType {
        case .pieces: return "Скільки упаковок купуєте"
        case .bottles: return "Скільки флаконів купуєте"
        case .syringes: return "Скільки шприців купуєте"
        case .units: return "Скільки одиниць купуєте"
        }
    }
    
    private func getVolumeLabel(for unitType: StockUnitType) -> String {
        switch unitType {
        case .pieces: return "Об'єм упаковки (мл)"
        case .bottles: return "Об'єм флакона (мл)"
        case .syringes: return "Об'єм шприца (мл)"
        case .units: return "Одиниць в упаковці"
        }
    }
    
    private func getVolumeHint(for unitType: StockUnitType) -> String {
        switch unitType {
        case .pieces: return "Скільки мл в одній упаковці"
        case .bottles: return "Скільки мл в одному флаконі"
        case .syringes: return "Скільки мл в одному шприці"
        case .units: return "Кількість одиниць в упаковці"
        }
    }
    
    private func getPriceLabel(for unitType: StockUnitType) -> String {
        switch unitType {
        case .pieces: return "Ціна за упаковку"
        case .bottles: return "Ціна за флакон"
        case .syringes: return "Ціна за шприц"
        case .units: return "Ціна за одиницю"
        }
    }
    
    private func getPriceHint(for unitType: StockUnitType) -> String {
        switch unitType {
        case .pieces: return "Закупочна ціна за одну упаковку"
        case .bottles: return "Закупочна ціна за один флакон"
        case .syringes: return "Закупочна ціна за один шприц"
        case .units: return "Закупочна ціна за одиницю"
        }
    }
    
    private func getInfoText(for unitType: StockUnitType) -> String {
        switch unitType {
        case .pieces: 
            return "Загальний об'єм: \(quantityPieces * unitsInPackage) мл (\(quantityPieces) упаковок по \(unitsInPackage) мл)"
        case .bottles: 
            return "Загальний об'єм: \(quantityPieces * unitsInPackage) мл (\(quantityPieces) флаконів по \(unitsInPackage) мл)"
        case .syringes: 
            return "Загальний об'єм: \(quantityPieces * unitsInPackage) мл (\(quantityPieces) шприців по \(unitsInPackage) мл)"
        case .units: 
            return "Загальна кількість: \(quantityPieces * unitsInPackage) одиниць (\(quantityPieces) упаковок по \(unitsInPackage) од.)"
        }
    }
    
    private func getDetailVolumeLabel(for unitType: StockUnitType) -> String {
        switch unitType {
        case .pieces: return "Об'єм упаковки"
        case .bottles: return "Об'єм флакона"
        case .syringes: return "Об'єм шприца"
        case .units: return "Одиниць в упаковці"
        }
    }
    
    private func getDetailVolumeUnit(for unitType: StockUnitType) -> String {
        switch unitType {
        case .pieces, .bottles, .syringes: return "мл"
        case .units: return "од."
        }
    }
}

struct DetailRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
        }
    }
}

struct TransactionRow: View {
    let transaction: StockTransaction
    
    private var transactionIcon: String {
        switch transaction.type {
        case .incoming:
            return "arrow.down.circle.fill"
        case .consumption:
            return "arrow.up.circle.fill"
        case .adjustment:
            return "pencil.circle.fill"
        case .expired:
            return "clock.badge.xmark.fill"
        }
    }
    
    private var transactionColor: Color {
        switch transaction.type {
        case .incoming:
            return .green
        case .consumption:
            return .red
        case .adjustment:
            return .blue
        case .expired:
            return .orange
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Иконка типа транзакции
            Image(systemName: transactionIcon)
                .font(.system(size: 20))
                .foregroundColor(transactionColor)
                .frame(width: 24, height: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.reason)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                HStack {
                    Text(transaction.type.displayName)
                        .font(.caption)
                        .foregroundColor(transactionColor)
                        .fontWeight(.semibold)
                    
                    Text("•")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                Text(DateFormatter.inventoryDateFormatter.string(from: transaction.createdAt))
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
            Text(transaction.displayQuantity)
                .font(.subheadline)
                    .fontWeight(.bold)
                .foregroundColor(transaction.isPositive ? .green : .red)
                
                Text(transaction.isPositive ? "Поступлення" : "Списання")
                    .font(.caption)
                    .foregroundColor(.secondary)
        }
        }
        .padding(.vertical, 2)
    }
}

// Вспомогательные Views для добавления поступлений и корректировок
struct AddIncomingView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    let stockItem: StockItem
    @Environment(\.dismiss) private var dismiss
    
    @State private var quantity = 0
    @State private var purchasePrice: Double
    
    init(stockItem: StockItem) {
        self.stockItem = stockItem
        // Инициализируем с текущей закупочной ценой
        self._purchasePrice = State(initialValue: stockItem.purchasePrice)
    }
    
    var totalCost: Double {
        Double(quantity) * purchasePrice
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Поступлення") {
                    HStack {
                        Text("Кількість")
                        Spacer()
                        TextField("Кількість", value: $quantity, format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 100)
                        Text(stockItem.unitType.displayName)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Закупочна ціна")
                            Text("За одиницю")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        TextField("Ціна", value: $purchasePrice, format: .currency(code: "UAH"))
                            .keyboardType(.decimalPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 100)
                    }
                    
                    if quantity > 0 && purchasePrice > 0 {
                        HStack {
                            Text("Загальна вартість")
                                .fontWeight(.medium)
                            Spacer()
                            Text(totalCost.formatted(.currency(code: "UAH")))
                                .fontWeight(.medium)
                                .foregroundColor(.blue)
                        }
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
            }
            .navigationTitle("Поступлення")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Додати") { 
                        addIncoming() 
                    }
                    .disabled(quantity <= 0 || purchasePrice <= 0)
                    .fontWeight(.semibold)
                }
            }
        }
    }
    
    private func addIncoming() {
        print("📦 Добавление поступления препарата")
        print("🆔 Stock Item ID: \(stockItem.id)")
        print("📦 Название: \(stockItem.name)")
        print("🔢 Количество: \(quantity)")
        print("💰 Закупочная цена: \(purchasePrice) грн")
        print("💰 Общая стоимость: \(totalCost) грн")
        
        adminViewModel.addStockIncoming(
            stockItemId: stockItem.id,
            quantity: quantity,
            purchasePrice: purchasePrice
        )
        
        print("✅ Поступление добавлено, закрываем экран")
        dismiss()
    }
}

struct AdjustStockView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    let stockItem: StockItem
    @Environment(\.dismiss) private var dismiss
    
    @State private var newQuantity: Int
    @State private var reason = ""
    @State private var showWarning = false
    
    init(stockItem: StockItem) {
        self.stockItem = stockItem
        self._newQuantity = State(initialValue: stockItem.currentStock)
    }
    
    // Вычисляемые свойства для расчетов
    private var difference: Int {
        newQuantity - stockItem.currentStock
    }
    
    private var costImpact: Double {
        Double(abs(difference)) * stockItem.purchasePrice
    }
    
    private var changeColor: Color {
        if difference > 0 { return .green }
        if difference < 0 { return .red }
        return .gray
    }
    
    private var changeIcon: String {
        if difference > 0 { return "plus.circle.fill" }
        if difference < 0 { return "minus.circle.fill" }
        return "equal.circle.fill"
    }
    
    private var isLargeChange: Bool {
        abs(difference) > stockItem.currentStock / 2 || newQuantity == 0
    }
    
    var body: some View {
        NavigationView {
            Form {
                // ПОТОЧНА ІНФОРМАЦІЯ
                Section("Поточний стан") {
                    HStack {
                        Text("Поточний залишок")
                        Spacer()
                        Text("\(stockItem.currentStock) \(stockItem.unitType.displayName)")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Мінімальний залишок")
                        Spacer()
                        Text("\(stockItem.minStock) \(stockItem.unitType.displayName)")
                            .foregroundColor(.orange)
                    }
                    
                    HStack {
                        Text("Поточна вартість залишків")
                        Spacer()
                        Text("\(Int(Double(stockItem.currentStock) * stockItem.purchasePrice)) грн")
                            .foregroundColor(.secondary)
                    }
                }
                
                // КОРЕКЦІЯ
                Section("Корекція залишків") {
                    HStack {
                        Text("Новий залишок")
                        Spacer()
                        TextField("Кількість", value: $newQuantity, format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 100)
                        Text(stockItem.unitType.displayName)
                            .foregroundColor(.secondary)
                    }
                    
                    TextField("Причина корекції", text: $reason, axis: .vertical)
                        .lineLimit(2...4)
                }
                
                // РОЗРАХУНКИ ЗМІН
                if difference != 0 {
                    Section("Розрахунок змін") {
                        HStack {
                            Image(systemName: changeIcon)
                                .foregroundColor(changeColor)
                            Text("Зміна кількості")
                            Spacer()
                            Text("\(difference > 0 ? "+" : "")\(difference) \(stockItem.unitType.displayName)")
                                .foregroundColor(changeColor)
                                .fontWeight(.semibold)
                        }
                        
                        HStack {
                            Image(systemName: "dollarsign.circle")
                                .foregroundColor(.blue)
                            Text("Вплив на вартість")
                            Spacer()
                            Text("\(difference > 0 ? "+" : "-")\(Int(costImpact)) грн")
                                .foregroundColor(changeColor)
                                .fontWeight(.semibold)
                        }
                        
                        HStack {
                            Image(systemName: "chart.line.uptrend.xyaxis")
                                .foregroundColor(.purple)
                            Text("Нова вартість залишків")
                            Spacer()
                            Text("\(Int(Double(newQuantity) * stockItem.purchasePrice)) грн")
                                .foregroundColor(.primary)
                                .fontWeight(.semibold)
                        }
                        
                        // Предупреждение о статусе запаса
                        if newQuantity <= stockItem.minStock {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.orange)
                                VStack(alignment: .leading) {
                                    Text("Увага!")
                                        .fontWeight(.semibold)
                                        .foregroundColor(.orange)
                                    Text("Залишок стане нижче мінімального рівня")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            .padding(.vertical, 4)
                        }
                        
                        if newQuantity == 0 {
                            HStack {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.red)
                                VStack(alignment: .leading) {
                                    Text("Критично!")
                                        .fontWeight(.semibold)
                                        .foregroundColor(.red)
                                    Text("Препарат буде повністю списаний")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("Корекція")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") { 
                        if isLargeChange {
                            showWarning = true
                        } else {
                            adjustStock()
                        }
                    }
                    .disabled(newQuantity < 0 || reason.isEmpty)
                }
            }
        }
        .alert("Підтвердження корекції", isPresented: $showWarning) {
            Button("Скасувати", role: .cancel) {}
            Button("Підтвердити", role: .destructive) { 
                adjustStock() 
            }
        } message: {
            Text("Ви вносите значну корекцію (\(abs(difference)) \(stockItem.unitType.displayName)). Це може вплинути на вартість залишків на \(Int(costImpact)) грн. Продовжити?")
        }
    }
    
    private func adjustStock() {
        adminViewModel.adjustStock(
            stockItemId: stockItem.id,
            newQuantity: newQuantity,
            reason: reason.isEmpty ? "Корекція залишків" : reason
        )
        dismiss()
    }
}

struct EditStockItemView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var stockItem: StockItem
    @Environment(\.dismiss) private var dismiss
    
    // Дополнительные состояния для редактирования
    @State private var hasExpiryDate: Bool
    @State private var selectedProcedureCategories: Set<UUID> = []
    
    init(stockItem: StockItem) {
        self._stockItem = State(initialValue: stockItem)
        self._hasExpiryDate = State(initialValue: stockItem.expiryDate != nil)
    }
    
    // Выносим вычисления в отдельные свойства
    // 🔥 УДАЛЕНО: marginPercentage и shouldShowMargin - больше не используются
    
    private var stockValueCost: Int {
        Int(Double(stockItem.currentStock) * stockItem.purchasePrice)
    }
    
    private var shouldShowStockValue: Bool {
        stockItem.currentStock > 0 && stockItem.purchasePrice > 0
    }
    
    private var unitDisplayText: String {
        switch stockItem.unitType {
        case .bottles: return "флаконів"
        case .syringes: return "шприців"
        case .pieces: return "шт"
        default: return "одиниць"
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                basicInfoSection
                dynamicFieldsSection
                settingsSection
                expirySection
                currentInfoSection
            }
            .navigationTitle("Редагування")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") { saveChanges() }
                        .disabled(stockItem.name.isEmpty)
                }
            }
        }
        .onChange(of: hasExpiryDate) { oldValue, newValue in
            if !newValue {
                stockItem.expiryDate = nil
            } else if stockItem.expiryDate == nil {
                stockItem.expiryDate = Date().addingTimeInterval(365 * 24 * 60 * 60)
            }
        }
    }
    
    // MARK: - Section Views
    
    private var basicInfoSection: some View {
                Section("Основна інформація") {
                    TextField("Назва препарату", text: $stockItem.name)
                .textInputAutocapitalization(.words)
                    
                    Picker("Тип одиниць", selection: $stockItem.unitType) {
                        ForEach(StockUnitType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
            .pickerStyle(.segmented)
            
            TextField("Постачальник", text: $stockItem.supplier)
                .textInputAutocapitalization(.words)
        }
    }
    
    private var dynamicFieldsSection: some View {
        Group {
            if stockItem.unitType == .units {
                Section("Інформація про одиниці") {
                    Text("Препарат рахується в одиницях (наприклад: Dysport, Botox)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else {
                Section("Інформація про упаковку") {
                    HStack {
                        Text("Одиниць в упаковці")
                        Spacer()
                        TextField("Кількість", value: $stockItem.unitsInPackage, format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                        Text(unitDisplayText)
                            .foregroundColor(.secondary)
                    }
                    
                    Text("Препарат рахується в упаковках (наприклад: крем 50мл, філер 1мл)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
    
    private var settingsSection: some View {
        Section("Налаштування складу") {
                    HStack {
                        Text("Мінімальний залишок")
                        Spacer()
                        TextField("Кількість", value: $stockItem.minStock, format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                Text(stockItem.unitType.displayName)
                    .foregroundColor(.secondary)
                    }
                    
                    HStack {
                Text("Закупочна ціна за одиницю")
                        Spacer()
                        TextField("Ціна", value: $stockItem.purchasePrice, format: .currency(code: "UAH"))
                            .keyboardType(.decimalPad)
                            .textFieldStyle(.roundedBorder)
                    .frame(width: 120)
                    }
        }
                }
                
    private var expirySection: some View {
                Section("Термін придатності") {
            Toggle("Має термін придатності", isOn: $hasExpiryDate)
            
            if hasExpiryDate {
                        DatePicker("Термін придатності", selection: Binding(
                    get: { stockItem.expiryDate ?? Date().addingTimeInterval(365 * 24 * 60 * 60) },
                            set: { stockItem.expiryDate = $0 }
                        ), displayedComponents: .date)
            }
        }
    }
    
    private var currentInfoSection: some View {
        Section("Поточна інформація") {
            HStack {
                Text("Поточний залишок")
                Spacer()
                Text("\(stockItem.currentStock) \(stockItem.unitType.displayName)")
                    .foregroundColor(.secondary)
            }
            
            if shouldShowStockValue {
                HStack {
                    Text("Вартість залишків")
                    Spacer()
                    Text("\(stockValueCost) грн")
                        .foregroundColor(.blue)
                        .fontWeight(.semibold)
                }
            }
            
            HStack {
                Text("Статус")
                Spacer()
                HStack {
                    Circle()
                        .fill(stockStatusColor)
                        .frame(width: 8, height: 8)
                    Text(stockStatusText)
                        .foregroundColor(stockStatusColor)
                        .fontWeight(.medium)
                }
            }
        }
    }
    
    private var stockStatusColor: Color {
        if stockItem.isExpired { return .red }
        if stockItem.isLowStock { return .orange }
        return .green
    }
    
    private var stockStatusText: String {
        if stockItem.isExpired { return "Прострочено" }
        if stockItem.isLowStock { return "Мало залишків" }
        return "В наявності"
    }
    
    private func saveChanges() {
        adminViewModel.updateStockItem(stockItem)
        dismiss()
    }
}

extension DateFormatter {
    static let inventoryDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        return formatter
    }()
}

#Preview {
    ProcedureInventoryView()
        .environmentObject(AdminViewModel())
} 
