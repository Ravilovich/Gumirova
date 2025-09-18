//
//  StockView.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI

enum ProductFilter: String, CaseIterable {
    case all = "Всього товарів"
    case inStock = "В наявності"
    case lowStock = "Закінчуються"
    
    var icon: String {
        switch self {
        case .all: return "cube.box.fill"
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
}

// MARK: - StockView (Косметика для продажи)
struct StockView: View {
    @StateObject private var viewModel = StockViewModel(defaultPurpose: .sale)
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var selectedProduct: Product? = nil
    @State private var showAddProduct = false
    @State private var showCart = false
    @State private var searchText = ""
    @State private var selectedFilter: ProductFilter = .all
    @State private var cartItems: Set<UUID> = []
    @State private var showingProductCart = false
    
    // Фильтрованные товары
    private var filteredProducts: [Product] {
        let baseProducts = viewModel.products
        
        let filteredByCategory = {
            switch selectedFilter {
            case .all:
                return baseProducts
            case .inStock:
                return baseProducts.filter { $0.currentStock > 0 }
            case .lowStock:
                return baseProducts.filter { $0.currentStock > 0 && $0.currentStock <= 10 }
            }
        }()
        
        let searchFiltered: [Product]
        if searchText.isEmpty {
            searchFiltered = filteredByCategory
        } else {
            searchFiltered = filteredByCategory.filter { product in
                product.name.localizedCaseInsensitiveContains(searchText) ||
                product.brandName.localizedCaseInsensitiveContains(searchText) ||
                product.category.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return searchFiltered.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
            VStack(spacing: 0) {
                    // Statistics Section
                    statsSection
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                    
                    // Items List
                    if filteredProducts.isEmpty {
                        EmptyStateView(
                            systemImage: "cube.box",
                            title: "Немає товарів",
                            message: "Додайте перший товар для продажу клієнтам",
                            buttonTitle: "Додати товар"
                        ) {
                            showAddProduct = true
                        }
                    } else {
                        List {
                            ForEach(filteredProducts, id: \.id) { product in
                                ProductItemRow(
                                    product: product,
                                    onTap: {
                                        selectedProduct = product
                                    },
                                    cartItems: $cartItems
                                )
                            }
                        }
                        .listStyle(PlainListStyle())
                    }
                    
                    Spacer()
                }
                
                // Floating button
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        
                        Button(action: {
                            if cartItems.isEmpty {
                                showAddProduct = true
                            } else {
                                showProductCart()
                            }
                        }) {
                            ZStack {
                                Circle()
                                    .fill(cartItems.isEmpty ? AppTheme.Colors.primary : Color.orange)
                                    .frame(width: 56, height: 56)
                                    .shadow(color: AppTheme.Shadow.medium, radius: 8, x: 0, y: 4)
                                
                                if cartItems.isEmpty {
                                    Image(systemName: "plus")
                                        .font(.system(size: 24, weight: .semibold))
                                        .foregroundColor(.white)
                                } else {
                                    HStack(spacing: 4) {
                                        Image(systemName: "cart.fill")
                                            .font(.system(size: 20, weight: .semibold))
                                            .foregroundColor(.white)
                                        
                                        Text("\(cartItems.count)")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(.white)
                                    }
                                }
                            }
                        }
                        .scaleEffect(cartItems.isEmpty ? 1.0 : 1.1)
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: cartItems.isEmpty)
                        .padding(.trailing, 20)
                        .padding(.bottom, 20)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Пошук товарів")
        }
        .sheet(isPresented: $showAddProduct) {
            AddProductView(productToEdit: nil) { product in
                viewModel.products.append(product)
                viewModel.saveProducts()
            }
        }
        .sheet(item: $selectedProduct) { product in
            ProductDetailView(product: product, onEdit: { editedProduct in
                if let index = viewModel.products.firstIndex(where: { $0.id == product.id }) {
                    viewModel.products[index] = editedProduct
                    viewModel.saveProducts()
                }
            }, onDelete: {
                viewModel.products.removeAll { $0.id == product.id }
                viewModel.saveProducts()
            })
        }
        .sheet(isPresented: $showingProductCart) {
            ProductCartView(
                cartItems: $cartItems,
                products: viewModel.products,
                isPresented: $showingProductCart
            )
        }
        .onAppear {
            viewModel.loadProductsIfNeeded()
        }
    }
    
    // MARK: - Helper Methods
    private var statsSection: some View {
        HStack(spacing: 20) {
            FilterableProductStatCard(
                filter: .all,
                title: "Всього товарів",
                value: "\(viewModel.products.count)",
                icon: "cube.box.fill",
                color: .blue,
                isSelected: selectedFilter == .all
            ) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    selectedFilter = .all
                }
            }
            
            FilterableProductStatCard(
                filter: .inStock,
                title: "В наявності",
                value: "\(viewModel.products.filter { $0.currentStock > 0 }.count)",
                icon: "checkmark.circle.fill",
                color: .green,
                isSelected: selectedFilter == .inStock
            ) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    selectedFilter = .inStock
                }
            }
            
            FilterableProductStatCard(
                filter: .lowStock,
                title: "Закінчуються",
                value: "\(viewModel.products.filter { $0.currentStock > 0 && $0.currentStock <= 10 }.count)",
                icon: "exclamationmark.circle.fill",
                color: .orange,
                isSelected: selectedFilter == .lowStock
            ) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    selectedFilter = .lowStock
                }
            }
        }
    }
    
    private func showProductCart() {
        showingProductCart = true
    }
}

// MARK: - FilterableProductStatCard
struct FilterableProductStatCard: View {
    let filter: ProductFilter
    let title: String
    let value: String
    let icon: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title2)
                    .foregroundColor(isSelected ? .white : color)
            
            Text(value)
                .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(isSelected ? .white : .primary)
            
            Text(title)
                .font(.caption)
                    .foregroundColor(isSelected ? .white.opacity(0.8) : .secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
            .frame(height: 80)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? color : Color(.systemGray6))
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - ProductItemRow
struct ProductItemRow: View {
    let product: Product
    let onTap: () -> Void
    @Binding var cartItems: Set<UUID>
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(product.name)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Text(product.brandName)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text("₴\(String(format: "%.2f", product.sellingPrice))")
                    .font(.subheadline)
                    .foregroundColor(.green)
                    .fontWeight(.semibold)
            }
            
            Spacer()
            
            VStack {
                Text("Запас: \(product.currentStock)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Button(action: {
                    if cartItems.contains(product.id) {
                        cartItems.remove(product.id)
                    } else {
                        cartItems.insert(product.id)
                    }
                }) {
                    Image(systemName: cartItems.contains(product.id) ? "cart.fill" : "cart")
                    .font(.title2)
                        .foregroundColor(cartItems.contains(product.id) ? .orange : .blue)
                }
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
    }
}

// MARK: - ProductCartView
struct ProductCartView: View {
    @Binding var cartItems: Set<UUID>
    let products: [Product]
    @Binding var isPresented: Bool
    
    var selectedProducts: [Product] {
        products.filter { cartItems.contains($0.id) }
    }
    
    var body: some View {
        NavigationView {
            VStack {
                if selectedProducts.isEmpty {
                    emptyCartView
                } else {
                    cartContentView
                }
            }
            .navigationTitle("Корзина товарів")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Закрити") {
                        isPresented = false
                    }
                }
            }
        }
    }
    
    private var emptyCartView: some View {
                    VStack(spacing: 20) {
                        Image(systemName: "cart")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        Text("Корзина порожня")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var cartContentView: some View {
        VStack {
                    List {
                ForEach(selectedProducts, id: \.id) { product in
                    CartItemRow(product: product) {
                        cartItems.remove(product.id)
                            }
                        }
                    }
                    
            cartTotalView
        }
    }
    
    private var cartTotalView: some View {
                    VStack(spacing: 16) {
                        HStack {
                            Text("Загальна сума:")
                                .font(.headline)
                            Spacer()
                            Text(String(format: "%.2f грн", totalPrice))
                                .font(.headline)
                                .fontWeight(.bold)
                        }
                        .padding(.horizontal)
                        
                        Button("Оформити продаж") {
                // showingClientPicker = true
                        }
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal)
                    }
                    .padding(.vertical)
                    .background(Color(.systemGroupedBackground))
    }
    
    private var totalPrice: Double {
        selectedProducts.reduce(0) { $0 + $1.sellingPrice }
            }
        }
        
// MARK: - Cart Item Row
struct CartItemRow: View {
    let product: Product
    let onRemove: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(product.name)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Text("₴\(String(format: "%.2f", product.sellingPrice))")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button(action: onRemove) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - AddProductView
struct AddProductView: View {
    let productToEdit: Product?
    let onSave: (Product) -> Void
    @Environment(\.dismiss) private var dismiss
    
    @State private var name = ""
    @State private var brand = ""
    @State private var category = ""
    @State private var sellingPrice = 0.0
    @State private var currentStock = 0
    @State private var description = ""
    @State private var expiryDate = Date()
    @State private var hasExpiryDate = false
    
    var body: some View {
        NavigationView {
            Form {
                Section("Основная информация") {
                    TextField("Название", text: $name)
                    TextField("Бренд", text: $brand)
                    TextField("Категория", text: $category)
                    TextField("Цена", value: $sellingPrice, format: .currency(code: "UAH"))
                    TextField("Количество", value: $currentStock, format: .number)
                    }
                
                Section("Описание") {
                    TextField("Описание", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                Section("Срок годности") {
                    Toggle("Есть срок годности", isOn: $hasExpiryDate)
                    
                    if hasExpiryDate {
                        DatePicker("Дата истечения", selection: $expiryDate, displayedComponents: .date)
                    }
                }
            }
            .navigationTitle(productToEdit == nil ? "Новый товар" : "Редактировать")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        saveProduct()
                    }
                    .disabled(name.isEmpty || brand.isEmpty)
                }
            }
            }
            .onAppear {
                if let product = productToEdit {
                    name = product.name
                brand = product.brandName
                    category = product.category
                sellingPrice = product.sellingPrice
                currentStock = product.currentStock
                description = product.notes ?? ""
            }
        }
    }
    
    private func saveProduct() {
        let product = Product(
            id: productToEdit?.id ?? UUID(),
            name: name,
            brandName: brand,
            category: category,
            sellingPrice: sellingPrice,
            purchasePrice: 0.0,
            currentStock: currentStock,
            minStock: 10,
            maxStock: 100,
            supplier: "",
            notes: description.isEmpty ? nil : description,
            isActive: true
        )
        
        onSave(product)
        dismiss()
    }
}

#Preview {
    StockView()
        .environmentObject(AdminViewModel())
        .environmentObject(ClientsViewModel())
} 