import SwiftUI

class StockViewModel: ObservableObject {
    @Published var products: [Product] = []
    @Published var searchText: String = ""
    @Published var showAddProduct: Bool = false
    @Published var selectedPurpose: ProductPurpose? = nil
    @Published var expandedBrands: Set<String> = []
    @Published var cart: [CartItem] = []
    @Published var showCartSheet: Bool = false

    init(defaultPurpose: ProductPurpose? = nil) {
        self.selectedPurpose = defaultPurpose
        
        // Подписываемся на уведомления об очистке данных
        NotificationCenter.default.addObserver(
            forName: .dataCleared,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleDataCleared()
        }
    }
    
    func loadProductsIfNeeded() {
        guard products.isEmpty else { return }
        self.products = DataService.shared.loadProducts()
    }

    func saveProducts() {
        DataService.shared.saveProducts(products)
    }

    var filteredProducts: [Product] {
        products.filter { product in
            (selectedPurpose == nil || product.purpose == selectedPurpose) &&
            (searchText.isEmpty ||
                product.name.localizedCaseInsensitiveContains(searchText) ||
                product.brand.localizedCaseInsensitiveContains(searchText) ||
                product.category.localizedCaseInsensitiveContains(searchText))
        }
    }

    var brands: [String] {
        Array(Set(filteredProducts.map { $0.brand })).sorted()
    }

    var productsByBrand: [String: [Product]] {
        Dictionary(grouping: filteredProducts, by: { $0.brand })
    }

    var cartCount: Int {
        cart.reduce(0) { $0 + $1.quantity }
    }

    func addToCart(_ product: Product) {
        if let idx = cart.firstIndex(where: { $0.product.id == product.id }) {
            cart[idx].quantity += 1
        } else {
            cart.append(CartItem(product: product, quantity: 1))
        }
    }
    
    private func handleDataCleared() {
        print("🧹 StockViewModel: Получено уведомление об очистке данных")
        // Очищаем локальные данные
        products = []
        cart = []
        print("✅ StockViewModel: Данные товаров очищены из памяти")
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
} 