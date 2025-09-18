import Foundation

class DataService {
    static let shared = DataService()
    private let productsKey = "products_key"
    private let clientsKey = "clients_key"
    private let appointmentsKey = "appointments_key"
    
    // MARK: Products
    func saveProducts(_ products: [Product]) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(products) {
            UserDefaults.standard.set(encoded, forKey: productsKey)
        }
    }
    
    func loadProducts() -> [Product] {
        guard let data = UserDefaults.standard.data(forKey: productsKey) else { 
            // Возвращаем пустой массив - больше никаких демо-данных
            return []
        }
        let decoder = JSONDecoder()
        if let decoded = try? decoder.decode([Product].self, from: data) {
            return decoded
        }
        return []
    }


    // MARK: Clients
    func saveClients(_ clients: [Client]) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(clients) {
            UserDefaults.standard.set(encoded, forKey: clientsKey)
        }
    }
    
    func loadClients() -> [Client] {
        guard let data = UserDefaults.standard.data(forKey: clientsKey) else { return [] }
        let decoder = JSONDecoder()
        if let decoded = try? decoder.decode([Client].self, from: data) {
            return decoded
        }
        return []
    }

    // MARK: Appointments
    func saveAppointments(_ appointments: [Appointment]) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(appointments) {
            UserDefaults.standard.set(encoded, forKey: appointmentsKey)
        }
    }
    
    func loadAppointments() -> [Appointment] {
        guard let data = UserDefaults.standard.data(forKey: appointmentsKey) else { 
            // Возвращаем пустой массив - больше никаких демо-данных
            return []
        }
        let decoder = JSONDecoder()
        if let decoded = try? decoder.decode([Appointment].self, from: data) {
            return decoded
        } else {
            // Если не удалось декодировать (структура изменилась), очищаем старые данные
            UserDefaults.standard.removeObject(forKey: appointmentsKey)
            return []
        }
    }
    


    // MARK: Procedures
    func saveProcedures(_ procedures: [Procedure]) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(procedures) {
            UserDefaults.standard.set(encoded, forKey: "procedures")
        }
    }
    
    func loadProcedures() -> [Procedure] {
        if let data = UserDefaults.standard.data(forKey: "procedures"),
           let decoded = try? JSONDecoder().decode([Procedure].self, from: data) {
            return decoded
        }
        // Возвращаем пустой массив - больше никаких демо-данных
        return []
    }

    // MARK: - Zones
    func saveZones(_ zones: [Zone]) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(zones) {
            UserDefaults.standard.set(encoded, forKey: "zones")
        }
    }
    
    func loadZones() -> [Zone] {
        guard let data = UserDefaults.standard.data(forKey: "zones") else { 
            return []
        }
        let decoder = JSONDecoder()
        if let decoded = try? decoder.decode([Zone].self, from: data) {
            return decoded
        }
        return []
    }
    
    // MARK: - Data Management
    func hasAnyData() -> Bool {
        let hasProducts = !self.loadProducts().isEmpty
        let hasClients = !self.loadClients().isEmpty
        let hasAppointments = !self.loadAppointments().isEmpty
        let hasProcedures = !self.loadProcedures().isEmpty
        
        return hasProducts || hasClients || hasAppointments || hasProcedures
    }
    
    func clearAllData() {
        // Удаляем все данные из UserDefaults
        UserDefaults.standard.removeObject(forKey: self.productsKey)
        UserDefaults.standard.removeObject(forKey: self.clientsKey)
        UserDefaults.standard.removeObject(forKey: self.appointmentsKey)
        UserDefaults.standard.removeObject(forKey: "procedures")
        UserDefaults.standard.removeObject(forKey: "zones")
        UserDefaults.standard.removeObject(forKey: "procedure_categories")
        UserDefaults.standard.removeObject(forKey: "stock_items")
        UserDefaults.standard.removeObject(forKey: "stock_transactions")
        UserDefaults.standard.removeObject(forKey: "client_drug_balances")
        UserDefaults.standard.removeObject(forKey: "client_balance_transactions")
        
        print("🗑️ Все данные приложения очищены")
    }
    
    func getDataSummary() -> String {
        let products = self.loadProducts()
        let clients = self.loadClients()
        let appointments = self.loadAppointments()
        let procedures = self.loadProcedures()
        let zones = self.loadZones()
        
        if !self.hasAnyData() {
            return "📱 Данные отсутствуют\nНачните добавлять клиентов, процедуры и товары"
        }
        
        var summary = "📊 Данные в приложении:\n"
        summary += "👥 Клиенты: \(clients.count)\n"
        summary += "📅 Записи: \(appointments.count)\n"
        summary += "⚕️ Процедуры: \(procedures.count)\n"
        summary += "📦 Товары: \(products.count)\n"
        summary += "🏢 Кабинеты: \(zones.count)"
        
        return summary
    }

    // MARK: - Procedure Categories (NEW)
    func saveProcedureCategories(_ categories: [ProcedureCategory]) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(categories) {
            UserDefaults.standard.set(encoded, forKey: "procedure_categories")
        }
    }
    
    func loadProcedureCategories() -> [ProcedureCategory] {
        guard let data = UserDefaults.standard.data(forKey: "procedure_categories") else { 
            return []
        }
        let decoder = JSONDecoder()
        if let decoded = try? decoder.decode([ProcedureCategory].self, from: data) {
            return decoded
        }
        return []
    }
    
    // MARK: - Stock Items
    func saveStockItems(_ stockItems: [StockItem]) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(stockItems) {
            UserDefaults.standard.set(encoded, forKey: "stock_items")
        }
    }
    
    func loadStockItems() -> [StockItem] {
        guard let data = UserDefaults.standard.data(forKey: "stock_items") else { 
            return []
        }
        let decoder = JSONDecoder()
        if let decoded = try? decoder.decode([StockItem].self, from: data) {
            return decoded
        }
        return []
    }
    
    // MARK: - Stock Transactions
    func saveStockTransactions(_ transactions: [StockTransaction]) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(transactions) {
            UserDefaults.standard.set(encoded, forKey: "stock_transactions")
        }
    }
    
    func loadStockTransactions() -> [StockTransaction] {
        guard let data = UserDefaults.standard.data(forKey: "stock_transactions") else { 
            return []
        }
        let decoder = JSONDecoder()
        if let decoded = try? decoder.decode([StockTransaction].self, from: data) {
            return decoded
        }
        return []
    }

    // MARK: - Analytics Support
    func getAppointmentAnalytics(from appointments: [Appointment]) -> [ProcedureAnalytics] {
        let analytics: [String: (revenue: Double, costs: Double, count: Int)] = [:]
        
        for _ in appointments {
            // Пока что возвращаем пустую аналитику, так как AppointmentProcedure и ConstructedProcedure - разные типы
            // TODO: Добавить аналитику когда будет интеграция нового конструктора процедур
        }
        
        return analytics.map { (categoryName, data) in
            let profit = data.revenue - data.costs
            let profitMargin = data.revenue > 0 ? (profit / data.revenue) * 100 : 0
            let averageCheck = data.count > 0 ? data.revenue / Double(data.count) : 0
            
            return ProcedureAnalytics(
                categoryName: categoryName,
                totalRevenue: data.revenue,
                totalCosts: data.costs,
                totalProfit: profit,
                profitMargin: profitMargin,
                procedureCount: data.count,
                averageCheck: averageCheck
            )
        }.sorted { $0.totalProfit > $1.totalProfit }
    }
    
    // MARK: - Client Drug Balances
    func saveClientDrugBalances(_ balances: [ClientDrugBalance]) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(balances) {
            UserDefaults.standard.set(encoded, forKey: "client_drug_balances")
        }
    }
    
    func loadClientDrugBalances() -> [ClientDrugBalance] {
        guard let data = UserDefaults.standard.data(forKey: "client_drug_balances") else { 
            return []
        }
        let decoder = JSONDecoder()
        if let decoded = try? decoder.decode([ClientDrugBalance].self, from: data) {
            return decoded
        }
        return []
    }
    
    // MARK: - Client Balance Transactions
    func saveClientBalanceTransactions(_ transactions: [ClientBalanceTransaction]) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(transactions) {
            UserDefaults.standard.set(encoded, forKey: "client_balance_transactions")
        }
    }
    
    func loadClientBalanceTransactions() -> [ClientBalanceTransaction] {
        guard let data = UserDefaults.standard.data(forKey: "client_balance_transactions") else { 
            return []
        }
        let decoder = JSONDecoder()
        if let decoded = try? decoder.decode([ClientBalanceTransaction].self, from: data) {
            return decoded
        }
        return []
    }
} 