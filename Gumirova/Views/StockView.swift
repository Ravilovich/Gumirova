//
//  StockView.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI

// Модели Product и ProductPurpose перенесены в Models/DataModels.swift

// CartItem модель перенесена в Models/DataModels.swift

// MARK: - StockView
struct StockView: View {
    @StateObject private var viewModel = StockViewModel()
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var selectedProduct: Product? = nil
    @State private var showAddProduct = false
    @State private var showCart = false
    @State private var showingAddStockItem = false
    @State private var showingIncomingSheet = false
    @State private var selectedStockItem: StockItem?
    @State private var searchText = ""
    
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
            viewModel.loadProductsIfNeeded()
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
            StatCard(
                title: "Всього препаратів",
                value: "\(adminViewModel.stockItems.filter { $0.isActive }.count)",
                icon: "pills.fill",
                color: .blue
            )
            
            StatCard(
                title: "В наявності",
                value: "\(adminViewModel.stockItems.filter { $0.isActive && $0.currentStock > 0 }.count)",
                icon: "checkmark.circle.fill",
                color: .green
            )
            
            StatCard(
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
                StockItemRow(stockItem: stockItem) {
                    selectedStockItem = stockItem
                }
            }
        }
        .listStyle(InsetGroupedListStyle())
        .refreshable {
            adminViewModel.syncStockWithSettings()
        }
    }
    
    private var filteredStockItems: [StockItem] {
        if searchText.isEmpty {
            return adminViewModel.stockItems.filter { $0.isActive }
        } else {
            return adminViewModel.stockItems.filter { $0.isActive && $0.name.localizedCaseInsensitiveContains(searchText) }
        }
    }
}

struct StatCard: View {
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

struct StockItemRow: View {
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
                        Text(DateFormatter.shortDate.string(from: expiryDate))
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

extension DateFormatter {
    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        return formatter
    }()
}

struct StockProductCard: View {
    let product: Product
    let onTap: () -> Void
    let onAddToCart: () -> Void
    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            if let imageData = product.imageData, let uiImage = UIImage(data: imageData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray6))
                    .frame(width: 56, height: 56)
                    .overlay(
                        Image(systemName: "cube.box")
                            .font(.system(size: 28, weight: .medium))
                            .foregroundColor(.gray)
                    )
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(product.name)
                    .font(.headline)
                Text(product.brand)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Text(product.category)
                    .font(.caption)
                    .foregroundColor(.secondary)
                HStack(spacing: 8) {
                    Text(String(format: "%.0f грн", product.sellingPrice))
                        .font(.title3).fontWeight(.bold)
                    Text("\(product.currentStock) шт")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(product.size)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                if let expiry = product.expiryDate {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.caption2)
                        Text(dateString(expiry))
                            .font(.caption2)
                            .foregroundColor(monthsLeft(expiry) <= 5 ? .red : .secondary)
                    }
                }
            }
            Spacer()
            Button(action: onAddToCart) {
                Image(systemName: "cart.badge.plus")
                    .font(.title2)
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(.systemBackground)).shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2))
        .onTapGesture { onTap() }
    }
    private func dateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter.string(from: date)
    }
    private func monthsLeft(_ date: Date) -> Int {
        let calendar = Calendar.current
        let now = Date()
        let comps = calendar.dateComponents([.month], from: now, to: date)
        return comps.month ?? 0
    }
}

// MARK: - AddProductView
struct AddProductView: View {
    @Environment(\.dismiss) private var dismiss
    let productToEdit: Product?
    let onSave: (Product) -> Void
    
    @State private var name = ""
    @State private var brand = ""
    @State private var category = ""
    @State private var purpose = ProductPurpose.sale
    @State private var size = ""
    @State private var currentStock = ""
    @State private var minStock = ""
    @State private var purchasePrice = ""
    @State private var sellingPrice = ""
    @State private var hasExpiryDate = false
    @State private var expiryDate = Date()
    @State private var recommendedDuration = ""
    @State private var supplier = ""
    @State private var tags = ""
    @State private var notes = ""
    @State private var showImagePicker = false
    @State private var selectedImage: UIImage?
    @State private var showAlert = false
    @State private var alertMessage = ""
    
    init(productToEdit: Product? = nil, onSave: @escaping (Product) -> Void) {
        self.productToEdit = productToEdit
        self.onSave = onSave
        // State vars инициализируются в .onAppear
    }
    
    var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !brand.trimmingCharacters(in: .whitespaces).isEmpty &&
        !category.trimmingCharacters(in: .whitespaces).isEmpty &&
        !size.trimmingCharacters(in: .whitespaces).isEmpty &&
        !currentStock.trimmingCharacters(in: .whitespaces).isEmpty &&
        !purchasePrice.trimmingCharacters(in: .whitespaces).isEmpty &&
        !sellingPrice.trimmingCharacters(in: .whitespaces).isEmpty
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    VStack {
                        if let selectedImage = selectedImage {
                            Image(uiImage: selectedImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 120, height: 120)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        } else if let imageData = productToEdit?.imageData, let uiImage = UIImage(data: imageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 120, height: 120)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        } else {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.gray.opacity(0.3))
                                .frame(width: 120, height: 120)
                                .overlay(
                                    VStack {
                                        Image(systemName: "camera")
                                            .font(.system(size: 30))
                                            .foregroundColor(.gray)
                                        Text("Додати фото")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                )
                        }
                        Button("Вибрати фото") {
                            showImagePicker = true
                        }
                        .buttonStyle(.bordered)
                        .padding(.top, 8)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                
                Section(header: Text("Призначення товару")) {
                    Picker("Призначення", selection: $purpose) {
                        ForEach(ProductPurpose.allCases.filter { $0 != .universal }, id: \.self) { purpose in
                            Text(purpose.rawValue).tag(purpose)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section(header: Text("Основна інформація")) {
                    TextField("Назва *", text: $name)
                        .textContentType(.name)
                    TextField("Бренд *", text: $brand)
                    TextField("Категорія *", text: $category)
                    TextField("Розмір (наприклад, 30 мл, 100 г) *", text: $size)
                }
                
                Section(header: Text("Залишки та ціни")) {
                    HStack {
                        TextField("Поточний залишок *", text: $currentStock)
                            .keyboardType(.numberPad)
                    }
                    HStack {
                        TextField("Закупівельна ціна *", text: $purchasePrice)
                            .keyboardType(.decimalPad)
                        TextField("Продажна ціна *", text: $sellingPrice)
                            .keyboardType(.decimalPad)
                    }
                }
                
                Section(header: Text("Додаткова інформація")) {
                    Toggle("Вказати термін придатності", isOn: $hasExpiryDate)
                    if hasExpiryDate {
                        DatePicker("Термін придатності", selection: $expiryDate, displayedComponents: .date)
                            .datePickerStyle(.compact)
                    }
                    TextField("Рекомендована тривалість використання", text: $recommendedDuration)
                    TextField("Постачальник", text: $supplier)
                    TextField("Теги (через кому)", text: $tags)
                    TextEditor(text: $notes)
                        .frame(height: 80)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.3)))
                        .foregroundColor(.primary)
                        .autocapitalization(.sentences)
                }
                Spacer(minLength: 0)
            }
            .scrollDismissesKeyboard(.interactively)
            .padding(.bottom, 16)
            .navigationTitle(productToEdit == nil ? "Додати товар" : "Редагувати товар")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(productToEdit == nil ? "Додати" : "Зберегти") {
                        saveProduct()
                    }
                    .disabled(!isFormValid)
                }
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(selectedImage: $selectedImage)
            }
            .alert("Помилка", isPresented: $showAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
            }
            .onAppear {
                if let product = productToEdit {
                    name = product.name
                    brand = product.brand
                    category = product.category
                    purpose = product.purpose
                    size = product.size
                    currentStock = String(product.currentStock)
                    minStock = String(product.minStock)
                    purchasePrice = String(product.purchasePrice)
                    sellingPrice = String(product.sellingPrice)
                    hasExpiryDate = product.expiryDate != nil
                    expiryDate = product.expiryDate ?? Date()
                    recommendedDuration = product.recommendedDuration
                    supplier = product.supplier
                    tags = product.tags.joined(separator: ", ")
                    notes = product.notes ?? ""
                    // selectedImage не трогаем, чтобы не затирать вручную выбранное фото
                } else {
                    purpose = .sale // По умолчанию 'Для продажу' при добавлении
                }
            }
        }
    }
    
    private func saveProduct() {
        guard let currentStockInt = Int(currentStock),
              let purchasePriceDouble = Double(purchasePrice),
              let sellingPriceDouble = Double(sellingPrice) else {
            alertMessage = "Перевірте правильність введених числових значень"
            showAlert = true
            return
        }
        let product = Product(
            id: productToEdit?.id ?? UUID(),
            name: name.trimmingCharacters(in: .whitespaces),
            brand: brand.trimmingCharacters(in: .whitespaces),
            category: category.trimmingCharacters(in: .whitespaces),
            purpose: purpose,
            size: size.trimmingCharacters(in: .whitespaces),
            currentStock: currentStockInt,
            minStock: 0,
            purchasePrice: purchasePriceDouble,
            sellingPrice: sellingPriceDouble,
            expiryDate: hasExpiryDate ? expiryDate : nil,
            recommendedDuration: recommendedDuration.trimmingCharacters(in: .whitespaces),
            supplier: supplier.trimmingCharacters(in: .whitespaces),
            tags: tags.isEmpty ? [] : tags.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) },
            notes: notes.isEmpty ? nil : notes.trimmingCharacters(in: .whitespaces),
            imageData: selectedImage?.jpegData(compressionQuality: 0.8) ?? productToEdit?.imageData,
            dateAdded: productToEdit?.dateAdded ?? Date()
        )
        onSave(product)
        dismiss()
    }
}

// MARK: - ImagePicker
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) private var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.selectedImage = image
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

struct CartSheetView: View {
    @Binding var cart: [CartItem]
    @Binding var showSheet: Bool
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @State private var showOrderForm = false
    @State private var showSuccessAlert = false
    @State private var selectedClientId: UUID? = nil
    @State private var showClientSelection = false

    var total: Double {
        cart.reduce(0) { $0 + Double($1.quantity) * $1.price }
    }
    
    var selectedClient: Client? {
        clientsViewModel.clients.first { $0.id == selectedClientId }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if cart.isEmpty {
                    Spacer()
                    Image(systemName: "cart")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    Text("Корзина порожня")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .padding(.top, 8)
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach($cart) { $item in
                                HStack(alignment: .center, spacing: 12) {
                                    if let imageData = item.product.imageData, let uiImage = UIImage(data: imageData) {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: 48, height: 48)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                    } else {
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(Color.gray.opacity(0.15))
                                            .frame(width: 48, height: 48)
                                            .overlay(
                                                Image(systemName: "photo")
                                                    .foregroundColor(.gray)
                                            )
                                    }
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.product.name)
                                            .font(.headline)
                                        Text("Ціна в корзині:")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                        HStack(spacing: 4) {
                                            Text("\(item.price, specifier: "%.2f")")
                                                .frame(width: 120)
                                            Text("грн")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    Spacer()
                                    HStack(spacing: 0) {
                                        Button(action: {
                                            if item.quantity > 1 {
                                                item.quantity -= 1
                                            }
                                        }) {
                                            Image(systemName: "minus.circle")
                                                .font(.title2)
                                                .foregroundColor(.primary)
                                        }
                                        .buttonStyle(.plain)
                                        Text("\(item.quantity)")
                                            .font(.title3)
                                            .frame(width: 32)
                                        Button(action: {
                                            item.quantity += 1
                                        }) {
                                            Image(systemName: "plus.circle")
                                                .font(.title2)
                                                .foregroundColor(.primary)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    Button(action: {
                                        if let idx = cart.firstIndex(where: { $0.id == item.id }) {
                                            cart.remove(at: idx)
                                        }
                                    }) {
                                        Image(systemName: "trash")
                                            .foregroundColor(.red)
                                    }
                                }
                                .padding(10)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Color(.systemGray6)))
                            }
                        }
                        .padding(.top, 8)
                        .padding(.horizontal)
                    }
                    VStack(spacing: 12) {
                        // Выбор клиента
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Клієнт для замовлення:")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            Button(action: { showClientSelection = true }) {
                                HStack {
                                    if let client = selectedClient {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("\(client.firstName) \(client.lastName)")
                                                .font(.subheadline)
                                                .foregroundColor(.primary)
                                            Text(client.phone)
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                    } else {
                                        Text("Оберіть клієнта")
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color(.systemGray6)))
                            }
                            .padding(.horizontal)
                        }
                        
                        HStack {
                            Text("Загалом:")
                                .font(.headline)
                            Spacer()
                            Text("\(total, specifier: "%.2f") грн")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.primary)
                        }
                        .padding(.horizontal)
                        
                        Button(action: { 
                            if selectedClient != nil {
                                showOrderForm = true 
                            }
                        }) {
                            Text(selectedClient != nil ? "Оформити замовлення" : "Оберіть клієнта")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(selectedClient != nil ? Color.primary : Color.gray)
                                .foregroundColor(.white)
                                .cornerRadius(14)
                        }
                        .disabled(selectedClient == nil)
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Закрити") { showSheet = false }
                }
            }
            .sheet(isPresented: $showClientSelection) {
                ClientSelectionView(selectedClientId: $selectedClientId, clients: clientsViewModel.clients)
            }
            .alert("Підтвердження", isPresented: $showOrderForm) {
                Button("Оформити", role: .destructive) {
                    processOrder()
                }
                Button("Скасувати", role: .cancel) {
                    showOrderForm = false
                }
            } message: {
                if let client = selectedClient {
                    Text("Оформити замовлення для \(client.firstName) \(client.lastName) на суму \(total, specifier: "%.2f") грн?")
                } else {
                    Text("Ви впевнені, що хочете оформити замовлення?")
                }
            }
            .alert("Замовлення оформлено!", isPresented: $showSuccessAlert) {
                Button("OK", role: .cancel) {
                    showSheet = false
                    cart = []
                }
            } message: {
                if let client = selectedClient {
                    Text("Замовлення для \(client.firstName) \(client.lastName) успішно оформлено!")
                } else {
                    Text("Замовлення успішно оформлено!")
                }
            }
        }
    }
    
    private func processOrder() {
        guard let client = selectedClient else { 
            print("❌ selectedClient is nil")
            return 
        }
        
        print("✅ Processing order for client: \(client.firstName) \(client.lastName)")
        print("📦 Cart items count: \(cart.count)")
        
        // Добавляем покупки клиенту
        for item in cart {
            let purchase = Purchase(
                id: UUID(),
                date: Date(),
                item: item.product.name,
                amount: Double(item.quantity) * item.price
            )
            
            print("🛒 Adding purchase: \(item.product.name) - \(item.quantity) x \(item.price) = \(purchase.amount)")
            
            guard let clientIndex = clientsViewModel.clients.firstIndex(where: { $0.id == client.id }),
                  clientIndex < clientsViewModel.clients.count else {
                print("❌ Client not found in clients array or index out of range")
                continue
            }
            
            // Безопасно добавляем покупку
            if clientIndex < clientsViewModel.clients.count {
                clientsViewModel.clients[clientIndex].purchases.append(purchase)
                print("✅ Purchase added to client at index: \(clientIndex)")
                print("📊 Client now has \(clientsViewModel.clients[clientIndex].purchases.count) purchases")
            }
        }
        
        // Сохраняем обновленный список клиентов
        clientsViewModel.saveClients()
        print("💾 Clients saved to DataService")
        
        // Очищаем корзину
        cart.removeAll()
        selectedClientId = nil
        
        showOrderForm = false
        showSuccessAlert = true
    }
    
    private var priceFormatter: NumberFormatter {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f
    }
}

#Preview {
    StockView()
        .environmentObject(AdminViewModel())
        .environmentObject(ClientsViewModel())
}

// MARK: - ClientSelectionView
struct ClientSelectionView: View {
    @Binding var selectedClientId: UUID?
    let clients: [Client]
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    
    var filteredClients: [Client] {
        if searchText.isEmpty { return clients }
        return clients.filter {
            $0.firstName.localizedCaseInsensitiveContains(searchText) ||
            $0.lastName.localizedCaseInsensitiveContains(searchText) ||
            $0.phone.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        NavigationView {
            VStack {
                SearchBar(text: $searchText, placeholder: "Пошук клієнта...")
                    .padding(.horizontal)
                
                if filteredClients.isEmpty {
                    Spacer()
                    Text("Клієнтів не знайдено")
                        .foregroundColor(.secondary)
                    Spacer()
                } else {
                    List(filteredClients) { client in
                        Button(action: {
                            selectedClientId = client.id
                            dismiss()
                        }) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("\(client.firstName) \(client.lastName)")
                                        .font(.headline)
                                        .foregroundColor(.primary)
                                    Text(client.phone)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                if selectedClientId == client.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .navigationTitle("Оберіть клієнта")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
            }
        }
    }
} 
