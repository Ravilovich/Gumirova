import SwiftUI

struct ProcedureInventoryView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var showingAddStockItem = false
    @State private var selectedStockItem: StockItem?
    @State private var searchText = ""
    
    var filteredStockItems: [StockItem] {
        if searchText.isEmpty {
            return adminViewModel.stockItems.filter { $0.isActive }
        } else {
            return adminViewModel.stockItems.filter { $0.isActive && $0.name.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Заголовок с уведомлениями
                headerSection
                
                // Список препаратов
                if filteredStockItems.isEmpty {
                    emptyStateView
                } else {
                    stockListView
                }
            }
            .navigationTitle("Склад препаратів")
            .navigationBarItems(
                trailing: Button(action: { showingAddStockItem = true }) {
                    Image(systemName: "plus")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
            )
            .searchable(text: $searchText, prompt: "Пошук препаратів")
        }
        .sheet(isPresented: $showingAddStockItem) {
            AddStockItemView()
                .environmentObject(adminViewModel)
        }
        .sheet(item: $selectedStockItem) { stockItem in
            StockItemDetailView(stockItem: stockItem)
                .environmentObject(adminViewModel)
        }
        .onAppear {
            adminViewModel.syncStockWithSettings()
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            // Уведомления о критических остатках
            if !adminViewModel.lowStockItems.isEmpty || !adminViewModel.expiredStockItems.isEmpty {
                warningSection
            }
            
            // Статистика
            statsSection
        }
        .padding()
        .background(Color(.systemGroupedBackground))
    }
    
    private var warningSection: some View {
        VStack(spacing: 8) {
            if !adminViewModel.expiredStockItems.isEmpty {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                    Text("\(adminViewModel.expiredStockItems.count) препаратів прострочено")
                        .font(.subheadline)
                        .foregroundColor(.red)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.red.opacity(0.1))
                .cornerRadius(8)
            }
            
            if !adminViewModel.lowStockItems.isEmpty {
                HStack {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(.orange)
                    Text("\(adminViewModel.lowStockItems.count) препаратів на вихідці")
                        .font(.subheadline)
                        .foregroundColor(.orange)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(8)
            }
        }
    }
    
    private var statsSection: some View {
        HStack(spacing: 20) {
            InventoryStatCard(
                title: "Всього препаратів",
                value: "\(adminViewModel.stockItems.filter { $0.isActive }.count)",
                icon: "pills.fill",
                color: .blue
            )
            
            InventoryStatCard(
                title: "В наявності",
                value: "\(adminViewModel.stockItems.filter { $0.isActive && $0.currentStock > 0 }.count)",
                icon: "checkmark.circle.fill",
                color: .green
            )
            
            InventoryStatCard(
                title: "Закінчуються",
                value: "\(adminViewModel.lowStockItems.count)",
                icon: "exclamationmark.circle.fill",
                color: .orange
            )
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "pills")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("Препарати не додані")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Додайте препарати для відстеження їх залишків")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Додати препарат") {
                showingAddStockItem = true
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
    
    private var stockListView: some View {
        List {
            ForEach(filteredStockItems, id: \.id) { stockItem in
                InventoryItemRow(stockItem: stockItem) {
                    selectedStockItem = stockItem
                }
            }
        }
        .listStyle(InsetGroupedListStyle())
        .refreshable {
            adminViewModel.syncStockWithSettings()
        }
    }
}

struct InventoryStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.headline)
                .fontWeight(.semibold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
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
                    
                    HStack {
                        Text("\(stockItem.currentStock) \(stockItem.unitType.displayName)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        if stockItem.isLowStock {
                            Text("• Мало залишків")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                        
                        if stockItem.isExpired {
                            Text("• Прострочений")
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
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

// MARK: - Support Views

struct AddStockItemView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var name = ""
    @State private var selectedPreparation: ZonePreparation?
    @State private var unitType: StockUnitType = .units
    @State private var unitsInPackage = 500
    @State private var currentStock = 0
    @State private var minStock = 50
    @State private var purchasePrice = 0.0
    @State private var supplier = ""
    @State private var expiryDate = Date().addingTimeInterval(365 * 24 * 60 * 60) // +1 год
    @State private var hasExpiryDate = true
    
    private var allPreparations: [ZonePreparation] {
        adminViewModel.procedureCategories.flatMap { category in
            category.zones.flatMap { zone in
                zone.preparations
            }
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Основна інформація") {
                    TextField("Назва препарату", text: $name)
                    
                    Picker("Тип одиниць", selection: $unitType) {
                        ForEach(StockUnitType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    
                    HStack {
                        Text("Одиниць в упаковці")
                        Spacer()
                        TextField("Кількість", value: $unitsInPackage, format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }
                }
                
                Section("Залишки") {
                    HStack {
                        Text("Поточний залишок")
                        Spacer()
                        TextField("Кількість", value: $currentStock, format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }
                    
                    HStack {
                        Text("Мінімальний залишок")
                        Spacer()
                        TextField("Кількість", value: $minStock, format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }
                }
                
                Section("Фінансова інформація") {
                    HStack {
                        Text("Закупочна ціна за упаковку")
                        Spacer()
                        TextField("Ціна", value: $purchasePrice, format: .currency(code: "UAH"))
                            .keyboardType(.decimalPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 100)
                    }
                    
                    TextField("Постачальник", text: $supplier)
                }
                
                Section("Термін придатності") {
                    Toggle("Має термін придатності", isOn: $hasExpiryDate)
                    
                    if hasExpiryDate {
                        DatePicker("Термін придатності", selection: $expiryDate, displayedComponents: .date)
                    }
                }
                
                if !allPreparations.isEmpty {
                    Section("Зв'язок з процедурами") {
                        Picker("Препарат з налаштувань", selection: $selectedPreparation) {
                            Text("Не вибрано").tag(nil as ZonePreparation?)
                            ForEach(allPreparations, id: \.id) { preparation in
                                Text(preparation.name).tag(preparation as ZonePreparation?)
                            }
                        }
                        
                        if selectedPreparation != nil {
                            Text("При виборі цього препарату в процедурі буде автоматично списуватись зі складу")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Новий препарат")
            .navigationBarItems(
                leading: Button("Скасувати") { dismiss() },
                trailing: Button("Зберегти") { saveStockItem() }
                    .disabled(name.isEmpty)
            )
        }
    }
    
    private func saveStockItem() {
        let stockItem = StockItem(
            name: name,
            linkedPreparationId: selectedPreparation?.id,
            unitType: unitType,
            unitsInPackage: unitsInPackage,
            currentStock: currentStock,
            minStock: minStock,
            purchasePrice: purchasePrice,
            supplier: supplier,
            expiryDate: hasExpiryDate ? expiryDate : nil
        )
        
        adminViewModel.addStockItem(stockItem)
        
        // Если есть текущий остаток, создаем транзакцию поступления
        if currentStock > 0 {
            adminViewModel.addStockIncoming(
                stockItemId: stockItem.id,
                quantity: currentStock,
                reason: "Початковий залишок"
            )
        }
        
        dismiss()
    }
}

struct StockItemDetailView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    let stockItem: StockItem
    @Environment(\.dismiss) private var dismiss
    
    @State private var showingAddIncoming = false
    @State private var showingAdjustment = false
    @State private var showingEdit = false
    
    var body: some View {
        NavigationView {
            List {
                // Основная информация
                Section("Інформація") {
                    DetailRow(title: "Назва", value: stockItem.name)
                    DetailRow(title: "Поточний залишок", value: "\(stockItem.currentStock) \(stockItem.unitType.displayName)")
                    DetailRow(title: "Мінімальний залишок", value: "\(stockItem.minStock) \(stockItem.unitType.displayName)")
                    DetailRow(title: "Одиниць в упаковці", value: "\(stockItem.unitsInPackage)")
                    
                    if !stockItem.supplier.isEmpty {
                        DetailRow(title: "Постачальник", value: stockItem.supplier)
                    }
                    
                    if let expiryDate = stockItem.expiryDate {
                        DetailRow(title: "Термін придатності", value: DateFormatter.inventoryDateFormatter.string(from: expiryDate))
                    }
                }
                
                // Статус
                Section("Статус") {
                    HStack {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 12, height: 12)
                        Text(stockItem.stockStatusText)
                        Spacer()
                    }
                }
                
                // Действия
                Section("Дії") {
                    Button("Поступлення товару") {
                        showingAddIncoming = true
                    }
                    
                    Button("Корекція залишків") {
                        showingAdjustment = true
                    }
                    
                    Button("Редагувати") {
                        showingEdit = true
                    }
                }
                
                // История операций
                Section("Історія операцій") {
                    let transactions = adminViewModel.getTransactions(for: stockItem.id)
                    if transactions.isEmpty {
                        Text("Операції відсутні")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(transactions, id: \.id) { transaction in
                            TransactionRow(transaction: transaction)
                        }
                    }
                }
            }
            .navigationTitle("Деталі препарату")
            .navigationBarItems(
                trailing: Button("Готово") { dismiss() }
            )
        }
        .sheet(isPresented: $showingAddIncoming) {
            AddIncomingView(stockItem: stockItem)
                .environmentObject(adminViewModel)
        }
        .sheet(isPresented: $showingAdjustment) {
            AdjustStockView(stockItem: stockItem)
                .environmentObject(adminViewModel)
        }
        .sheet(isPresented: $showingEdit) {
            EditStockItemView(stockItem: stockItem)
                .environmentObject(adminViewModel)
        }
    }
    
    private var statusColor: Color {
        if stockItem.isExpired { return .red }
        if stockItem.isLowStock { return .orange }
        return .green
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
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.reason)
                    .font(.subheadline)
                Text(DateFormatter.inventoryDateFormatter.string(from: transaction.createdAt))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Text(transaction.displayQuantity)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(transaction.isPositive ? .green : .red)
        }
    }
}

// Вспомогательные Views для добавления поступлений и корректировок
struct AddIncomingView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    let stockItem: StockItem
    @Environment(\.dismiss) private var dismiss
    
    @State private var quantity = 0
    @State private var reason = ""
    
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
                    
                    TextField("Причина поступлення", text: $reason)
                }
            }
            .navigationTitle("Поступлення")
            .navigationBarItems(
                leading: Button("Скасувати") { dismiss() },
                trailing: Button("Додати") { addIncoming() }
                    .disabled(quantity <= 0)
            )
        }
    }
    
    private func addIncoming() {
        adminViewModel.addStockIncoming(
            stockItemId: stockItem.id,
            quantity: quantity,
            reason: reason.isEmpty ? "Поступлення товару" : reason
        )
        dismiss()
    }
}

struct AdjustStockView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    let stockItem: StockItem
    @Environment(\.dismiss) private var dismiss
    
    @State private var newQuantity: Int
    @State private var reason = ""
    
    init(stockItem: StockItem) {
        self.stockItem = stockItem
        self._newQuantity = State(initialValue: stockItem.currentStock)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Корекція залишків") {
                    HStack {
                        Text("Поточний залишок")
                        Spacer()
                        Text("\(stockItem.currentStock) \(stockItem.unitType.displayName)")
                            .foregroundColor(.secondary)
                    }
                    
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
                    
                    TextField("Причина корекції", text: $reason)
                }
            }
            .navigationTitle("Корекція")
            .navigationBarItems(
                leading: Button("Скасувати") { dismiss() },
                trailing: Button("Зберегти") { adjustStock() }
                    .disabled(newQuantity < 0)
            )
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
    
    init(stockItem: StockItem) {
        self._stockItem = State(initialValue: stockItem)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Основна інформація") {
                    TextField("Назва препарату", text: $stockItem.name)
                    
                    Picker("Тип одиниць", selection: $stockItem.unitType) {
                        ForEach(StockUnitType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    
                    HStack {
                        Text("Одиниць в упаковці")
                        Spacer()
                        TextField("Кількість", value: $stockItem.unitsInPackage, format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }
                }
                
                Section("Налаштування") {
                    HStack {
                        Text("Мінімальний залишок")
                        Spacer()
                        TextField("Кількість", value: $stockItem.minStock, format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }
                    
                    HStack {
                        Text("Закупочна ціна")
                        Spacer()
                        TextField("Ціна", value: $stockItem.purchasePrice, format: .currency(code: "UAH"))
                            .keyboardType(.decimalPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 100)
                    }
                    
                    TextField("Постачальник", text: $stockItem.supplier)
                }
                
                Section("Термін придатності") {
                    if stockItem.expiryDate != nil {
                        DatePicker("Термін придатності", selection: Binding(
                            get: { stockItem.expiryDate ?? Date() },
                            set: { stockItem.expiryDate = $0 }
                        ), displayedComponents: .date)
                    } else {
                        Button("Додати термін придатності") {
                            stockItem.expiryDate = Date().addingTimeInterval(365 * 24 * 60 * 60)
                        }
                    }
                }
            }
            .navigationTitle("Редагування")
            .navigationBarItems(
                leading: Button("Скасувати") { dismiss() },
                trailing: Button("Зберегти") { saveChanges() }
                    .disabled(stockItem.name.isEmpty)
            )
        }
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