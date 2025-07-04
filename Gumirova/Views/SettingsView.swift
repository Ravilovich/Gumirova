import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var adminViewModel: AdminViewModel
    
    // Состояния для раскрытия секций (не используется больше)
    
    // Состояния для модальных окон
    @State private var showProcedureList = false
    @State private var showZoneList = false
    
    var body: some View {
        NavigationView {
            List {
                // --- Навигация к Процедурам ---
                Button(action: { showProcedureList = true }) {
                    HStack(spacing: 12) {
                            ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.pink.opacity(0.15))
                                .frame(width: 32, height: 32)
                                Image(systemName: "scissors")
                                    .foregroundColor(.pink)
                                .font(.system(size: 16, weight: .medium))
                            }
                        
                        VStack(alignment: .leading, spacing: 2) {
                                Text("Процедури")
                                    .font(.headline)
                                .fontWeight(.bold)
                                    .foregroundColor(.primary)
                            Text("Створення та управління процедурами.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        
                Spacer()
                        
                            Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                            .font(.system(size: 14, weight: .medium))
                    }
                    .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                
                // --- Навигация к Адресам кабинетов ---
                Button(action: { showZoneList = true }) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.blue.opacity(0.15))
                                .frame(width: 32, height: 32)
                            Image(systemName: "mappin.and.ellipse")
                                .foregroundColor(.blue)
                                .font(.system(size: 16, weight: .medium))
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Адреси кабінетів")
                                .font(.headline)
                                .fontWeight(.bold)
                                            .foregroundColor(.primary)
                            Text("Управління адресами та кабінетами.")
                                .font(.subheadline)
                                            .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                                            .foregroundColor(.secondary)
                            .font(.system(size: 14, weight: .medium))
                    }
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
                
                
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Адміністрування")
            .onAppear {
                adminViewModel.loadDataIfNeeded()
            }
        }
        .sheet(isPresented: $showProcedureList) {
            ProcedureCategoriesScreen()
        }
        .sheet(isPresented: $showZoneList) {
            ZoneListScreen()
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
                Section {
                    Toggle("Активна", isOn: $zone.isActive)
                }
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
    @State private var newZone = Zone(name: "", address: "", isActive: true)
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
                
                // Индикатор статуса
                if zone.isActive {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.caption)
                } else {
                    Image(systemName: "pause.circle.fill")
                        .foregroundColor(.orange)
                        .font(.caption)
                }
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
        NavigationView {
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
            .navigationTitle("Категорії процедур")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showAddCategory = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddCategory) {
                ProcedureCategoryEditView(category: $newCategory, isNew: true) {
                    adminViewModel.addProcedureCategory(newCategory)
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
                                .font(.headline)
                            
                            Text("\(zone.preparations.count) препаратів • \(zone.baseDuration) хв")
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
    
    var body: some View {
        List {
            Section(header: Text("Інформація")) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(zone.name)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Тривалість: \(zone.baseDuration) хвилин")
                        .font(.body)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }
            
            Section(header: Text("Препарати")) {
                ForEach(zone.preparations) { preparation in
                    PreparationDetailRow(preparation: preparation)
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
                Text(preparation.name)
                    .font(.headline)
                
                Spacer()
                
                Text("\(Int(preparation.sellingPrice)) грн")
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
                
                Text("собів: \(Int(preparation.purchasePrice))")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
            }
            
            if !preparation.supplier.isEmpty {
                Text("Постачальник: \(preparation.supplier)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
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
                                Text("\(zone.preparations.count) препаратів • \(zone.baseDuration) хв")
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
    @State private var newPreparation = ZonePreparation(name: "", volume: "", purchasePrice: 0, sellingPrice: 0, supplier: "")
    @State private var showAlert = false
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Інформація про зону")) {
                    TextField("Назва зони", text: $zone.name)
                    HStack {
                        Text("Тривалість (хв)")
                        Spacer()
                        TextField("30", value: $zone.baseDuration, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 60)
                    }
                }
                
                Section(header: Text("Препарати")) {
                    ForEach(zone.preparations.indices, id: \.self) { index in
                        let preparation = zone.preparations[index]
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(preparation.name)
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
                                Text("\(Int(preparation.sellingPrice)) грн (собів: \(Int(preparation.purchasePrice)))")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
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
                ZonePreparationEditView(preparation: $newPreparation, isNew: true)
            }
            .sheet(item: $editingPreparation) { preparation in
                if let index = zone.preparations.firstIndex(where: { $0.id == preparation.id }) {
                    ZonePreparationEditView(preparation: $zone.preparations[index], isNew: false)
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
    @State private var showAlert = false
    @State private var selectedStockItem: StockItem?
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Основна інформація")) {
                    TextField("Назва препарату", text: $preparation.name)
                    TextField("Об'єм (наприклад: 1мл)", text: $preparation.volume)
                    TextField("Постачальник", text: $preparation.supplier)
                }
                
                Section(header: Text("Ціни")) {
                    HStack {
                        Text("Ціна закупки")
                        Spacer()
                        TextField("0", value: $preparation.purchasePrice, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("грн")
                    }
                    
                    HStack {
                        Text("Ціна продажу")
                        Spacer()
                        TextField("0", value: $preparation.sellingPrice, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("грн")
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
                        if preparation.name.trimmingCharacters(in: .whitespaces).isEmpty {
                            showAlert = true
                        } else {
                            savePreparation()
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
    }
    
    private func savePreparation() {
        // Обновляем связь на складе
        updateStockItemConnection()
        
        // Синхронизируем склад с настройками
        adminViewModel.syncStockWithSettings()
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

#Preview {
    SettingsView()
        .environmentObject(AdminViewModel())
} 