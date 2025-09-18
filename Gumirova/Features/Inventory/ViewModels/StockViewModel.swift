import SwiftUI
import Combine

@MainActor
class StockViewModel: ObservableObject {
    @Published var products: [Product] = []
    @Published var stockItems: [StockItem] = []
    @Published var searchText: String = ""
    @Published var showAddProduct: Bool = false
    @Published var selectedPurpose: ProductPurpose? = nil
    @Published var expandedBrands: Set<String> = []
    @Published var cart: [CartItem] = []
    @Published var showCartSheet: Bool = false
    @Published var isRefreshing = false
    
    // Локальные состояния для работы без синхронизации
    @Published var isOnline: Bool = true
    @Published var pendingChanges: Int = 0
    
    private let dataService = DataService.shared
    private var cancellables = Set<AnyCancellable>()

    init(defaultPurpose: ProductPurpose? = nil) {
        self.selectedPurpose = defaultPurpose
        
        // Загружаем локальные данные
        loadAllData()
        
        // Подписываемся на уведомления для обновления данных
        NotificationCenter.default.publisher(for: .dataRestored)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.handleDataRestored()
            }
            .store(in: &cancellables)
    }
    
    private func handleDataRestored() {
        print("📱 StockViewModel получил уведомление о восстановлении данных")
        
        // Небольшая задержка для стабильности
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.loadAllData()
        }
    }
    
    private func loadAllData() {
        loadProducts()
        loadStockItems()
        updateCartQuantities()
    }
    
    func loadProducts() {
        products = dataService.loadProducts()
        print("📦 Загружено \(products.count) продуктов")
    }
    
    func loadStockItems() {
        stockItems = dataService.loadStockItems()
        print("📦 Загружено \(stockItems.count) позиций склада")
    }
    
    func addProduct(_ product: Product) {
        products.append(product)
        dataService.saveProducts(products)
        print("➕ Добавлен продукт: \(product.name)")
    }
    
    func updateProduct(_ product: Product) {
        if let index = products.firstIndex(where: { $0.id == product.id }) {
            products[index] = product
            dataService.saveProducts(products)
            print("✏️ Обновлен продукт: \(product.name)")
        }
    }
    
    func deleteProduct(_ product: Product) {
        products.removeAll { $0.id == product.id }
        stockItems.removeAll { $0.linkedPreparationId == product.id }
        dataService.saveProducts(products)
        dataService.saveStockItems(stockItems)
        print("🗑️ Удален продукт: \(product.name)")
    }
    
    func saveProducts() {
        dataService.saveProducts(products)
        print("💾 Продукты сохранены")
    }
    
    func loadProductsIfNeeded() {
        if products.isEmpty {
            loadProducts()
        }
    }
    
    func addStockItem(_ stockItem: StockItem) {
        stockItems.append(stockItem)
        dataService.saveStockItems(stockItems)
        print("➕ Добавлен товар на склад: \(stockItem.name)")
    }
    
    func updateStockItem(_ stockItem: StockItem) {
        if let index = stockItems.firstIndex(where: { $0.id == stockItem.id }) {
            stockItems[index] = stockItem
            dataService.saveStockItems(stockItems)
            print("✏️ Обновлен товар на складе: \(stockItem.name)")
        }
    }
    
    func deleteStockItem(_ stockItem: StockItem) {
        stockItems.removeAll { $0.id == stockItem.id }
        dataService.saveStockItems(stockItems)
        print("🗑️ Удален товар со склада: \(stockItem.name)")
    }
    
    func updateStock(for productId: UUID, quantity: Int) {
        if let index = stockItems.firstIndex(where: { $0.linkedPreparationId == productId }) {
            stockItems[index].currentStock = quantity
            dataService.saveStockItems(stockItems)
            print("📦 Обновлено количество товара: \(quantity)")
        }
    }
    
    func addToCart(stockItem: StockItem, quantity: Int) {
        // Создаем временный продукт для совместимости с CartItem
        let tempProduct = Product(
            name: stockItem.name,
            brandName: "",
            category: "Препараты",
            sellingPrice: 0,
            purchasePrice: stockItem.purchasePrice,
            currentStock: stockItem.currentStock,
            minStock: stockItem.minStock,
            maxStock: 0,
            supplier: stockItem.supplier
        )
        
        let newItem = CartItem(
            product: tempProduct,
            quantity: quantity
        )
        
        cart.append(newItem)
        updateCartQuantities()
        print("🛒 Добавлен в корзину: \(stockItem.name) x\(quantity)")
    }
    
    func removeFromCart(item: CartItem) {
        cart.removeAll { $0.id == item.id }
        updateCartQuantities()
        print("🛒 Удален из корзины: \(item.product.name)")
    }
    
    func clearCart() {
        cart.removeAll()
        updateCartQuantities()
        print("🛒 Корзина очищена")
    }
    
    func confirmPurchase() {
        // Уменьшаем количество товаров на складе
        for cartItem in cart {
            if let stockIndex = stockItems.firstIndex(where: { $0.name == cartItem.product.name }) {
                stockItems[stockIndex].currentStock -= cartItem.quantity
                
                // Если товар закончился, удаляем его
                if stockItems[stockIndex].currentStock <= 0 {
                    stockItems.remove(at: stockIndex)
                }
            }
        }
        
        // Сохраняем обновленный склад
        dataService.saveStockItems(stockItems)
        
        // Очищаем корзину
        clearCart()
        
        print("✅ Покупка подтверждена")
    }
    
    private func updateCartQuantities() {
        // Обновляем количество доступных товаров с учетом корзины
        // Эта функция может быть расширена для более сложной логики
    }
    
    func refreshData() {
        isRefreshing = true
        
        // Имитируем загрузку данных
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.loadAllData()
            self.isRefreshing = false
        }
    }
    
    // MARK: - Computed Properties
    
    var filteredProducts: [Product] {
        var filtered = products
        
        if let purpose = selectedPurpose {
            // Purpose свойство отсутствует, пропускаем фильтрацию
            _ = purpose
        }
        
        if !searchText.isEmpty {
            filtered = filtered.filter { product in
                product.name.localizedCaseInsensitiveContains(searchText) ||
                product.brandName.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return filtered
    }
    
    var filteredStockItems: [StockItem] {
        var filtered = stockItems
        
        if let purpose = selectedPurpose {
            // Purpose свойство отсутствует, пропускаем фильтрацию
            _ = purpose
        }
        
        if !searchText.isEmpty {
            filtered = filtered.filter { stockItem in
                stockItem.name.localizedCaseInsensitiveContains(searchText) ||
                stockItem.supplier.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return filtered
    }
    
    var groupedStockItems: [String: [StockItem]] {
        Dictionary(grouping: filteredStockItems) { $0.supplier }
    }
    
    var totalCartItems: Int {
        cart.reduce(0) { $0 + $1.quantity }
    }
    
    var totalCartValue: Double {
        cart.reduce(0.0) { total, item in
            // CartItem содержит product с ценой
            return total + item.totalPrice
        }
    }
    
    func getStockItem(for productId: UUID) -> StockItem? {
        return stockItems.first { $0.linkedPreparationId == productId }
    }
    
    func getProduct(for stockItemId: UUID) -> Product? {
        guard let stockItem = stockItems.first(where: { $0.id == stockItemId }) else { return nil }
        return products.first { $0.id == stockItem.linkedPreparationId }
    }
    
    func getCartQuantity(for stockItemId: UUID) -> Int {
        // CartItem имеет product и quantity, но не stockItemId
        // Используем связь по имени продукта как временное решение
        guard let stockItem = stockItems.first(where: { $0.id == stockItemId }) else { return 0 }
        return cart.filter { $0.product.name == stockItem.name }.reduce(0) { $0 + $1.quantity }
    }
    
    func getAvailableQuantity(for stockItemId: UUID) -> Int {
        guard let stockItem = stockItems.first(where: { $0.id == stockItemId }) else { return 0 }
        let cartQuantity = getCartQuantity(for: stockItemId)
        return max(0, stockItem.currentStock - cartQuantity)
    }
    
    // MARK: - Статистика
    
    var totalProducts: Int {
        products.count
    }
    
    var totalStockItems: Int {
        stockItems.count
    }
    
    var totalStockValue: Double {
        stockItems.reduce(0.0) { $0 + ($1.purchasePrice * Double($1.currentStock) / Double($1.unitsInPackage)) }
    }
    
    var lowStockItems: [StockItem] {
        stockItems.filter { $0.currentStock <= 5 }
    }
    
    var outOfStockItems: [StockItem] {
        stockItems.filter { $0.currentStock == 0 }
    }
    
    func getStatistics() -> (products: Int, stockItems: Int, totalValue: Double, lowStock: Int, outOfStock: Int) {
        return (
            products: totalProducts,
            stockItems: totalStockItems,
            totalValue: totalStockValue,
            lowStock: lowStockItems.count,
            outOfStock: outOfStockItems.count
        )
    }
    
    // MARK: - Поиск и фильтрация
    
    func searchProducts(by text: String) -> [Product] {
        if text.isEmpty {
            return products
        }
        
        return products.filter { product in
            product.name.localizedCaseInsensitiveContains(text) ||
            product.brandName.localizedCaseInsensitiveContains(text) ||
            product.category.localizedCaseInsensitiveContains(text)
        }
    }
    
    func searchStockItems(by text: String) -> [StockItem] {
        if text.isEmpty {
            return stockItems
        }
        
        return stockItems.filter { stockItem in
            stockItem.name.localizedCaseInsensitiveContains(text) ||
            stockItem.supplier.localizedCaseInsensitiveContains(text)
        }
    }
    
    func filterByPurpose(_ purpose: ProductPurpose) -> [Product] {
        // Purpose свойство отсутствует в модели Product, возвращаем все продукты
        return products
    }
    
    func filterStockItemsByPurpose(_ purpose: ProductPurpose) -> [StockItem] {
        // Возвращаем все элементы склада, так как нет связи с purpose
        return stockItems
    }
    
    // MARK: - Управление брендами
    
    func toggleBrandExpansion(_ brand: String) {
        if expandedBrands.contains(brand) {
            expandedBrands.remove(brand)
        } else {
            expandedBrands.insert(brand)
        }
    }
    
    func isBrandExpanded(_ brand: String) -> Bool {
        return expandedBrands.contains(brand)
    }
    
    var allBrands: [String] {
        Set(products.map { $0.brandName }).sorted()
    }
    
    func getProductsForBrand(_ brand: String) -> [Product] {
        return products.filter { $0.brandName == brand }
    }
    
    func getStockItemsForBrand(_ brand: String) -> [StockItem] {
        // У StockItem нет свойства brand, используем supplier
        return stockItems.filter { $0.supplier == brand }
    }
}

// MARK: - Расширения для удобства
extension StockViewModel {
    func canAddToCart(stockItem: StockItem, quantity: Int) -> Bool {
        let availableQuantity = getAvailableQuantity(for: stockItem.id)
        return quantity <= availableQuantity
    }
    
    func getMaxQuantityForCart(stockItem: StockItem) -> Int {
        return getAvailableQuantity(for: stockItem.id)
    }
    
    func isProductInStock(productId: UUID) -> Bool {
        return stockItems.contains { $0.linkedPreparationId == productId && $0.currentStock > 0 }
    }
    
    func getTotalQuantityForProduct(productId: UUID) -> Int {
        return stockItems.filter { $0.linkedPreparationId == productId }.reduce(0) { $0 + $1.currentStock }
    }
} 