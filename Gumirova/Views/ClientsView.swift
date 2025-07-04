//
//  ClientsView.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI

// Модели данных перенесены в Models/DataModels.swift

struct EditClientView: View {
    @Binding var client: Client
    @Environment(\.dismiss) private var dismiss
    // Локальные копии для редактирования
    @State private var firstName: String
    @State private var lastName: String
    @State private var phone: String
    @State private var email: String
    @State private var instagram: String
    @State private var hasBirthDate: Bool
    @State private var birthDateValue: Date
    @State private var country: String
    @State private var city: String
    @State private var npAddress: String
    @State private var comment: String
    @State private var showAlert = false
    @State private var photo: UIImage? = nil
    @State private var showImagePicker = false
    
    init(client: Binding<Client>) {
        _client = client
        _firstName = State(initialValue: client.wrappedValue.firstName)
        _lastName = State(initialValue: client.wrappedValue.lastName)
        _phone = State(initialValue: client.wrappedValue.phone)
        _email = State(initialValue: client.wrappedValue.email ?? "")
        _instagram = State(initialValue: client.wrappedValue.instagram ?? "")
        _hasBirthDate = State(initialValue: client.wrappedValue.birthDate != nil)
        _birthDateValue = State(initialValue: client.wrappedValue.birthDate ?? Date())
        _country = State(initialValue: client.wrappedValue.country)
        _city = State(initialValue: client.wrappedValue.city)
        _npAddress = State(initialValue: client.wrappedValue.npAddress)
        _comment = State(initialValue: client.wrappedValue.comment ?? "")
        _photo = State(initialValue: client.wrappedValue.photoData != nil ? UIImage(data: client.wrappedValue.photoData!) : nil)
    }
    
    var isFormValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !phone.trimmingCharacters(in: .whitespaces).isEmpty
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    Button(action: { showImagePicker = true }) {
                        if let photo = photo {
                            Image(uiImage: photo)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 100, height: 100)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.blue, lineWidth: 2))
                        } else {
                            ZStack {
                                Circle()
                                    .fill(Color.gray.opacity(0.2))
                                    .frame(width: 100, height: 100)
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 36))
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                    .padding(.top)
                    .sheet(isPresented: $showImagePicker) {
                        ImagePicker(selectedImage: $photo)
                    }
                    TextField("Ім'я *", text: $firstName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    TextField("Прізвище *", text: $lastName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    TextField("Телефон *", text: $phone)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .keyboardType(.phonePad)
                    TextField("Email", text: $email)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .keyboardType(.emailAddress)
                    TextField("Instagram", text: $instagram)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    Toggle("Вказати дату народження", isOn: $hasBirthDate)
                    if hasBirthDate {
                        DatePicker("Дата народження", selection: $birthDateValue, displayedComponents: .date)
                            .datePickerStyle(.compact)
                    }
                    TextField("Країна", text: $country)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    TextField("Місто", text: $city)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    TextField("Адреса НП", text: $npAddress)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    TextEditor(text: $comment)
                        .frame(height: 80)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.3)))
                        .padding(.top, 4)
                        .background(Color(.systemBackground))
                        .cornerRadius(8)
                        .padding(.bottom, 8)
                        .foregroundColor(.primary)
                        .autocapitalization(.sentences)
                }
                .padding()
            }
            .navigationTitle("Редагувати клієнта")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") {
                        if isFormValid {
                            saveChanges()
                        } else {
                            showAlert = true
                        }
                    }
                    .disabled(!isFormValid)
                }
            }
            .alert(isPresented: $showAlert) {
                Alert(title: Text("Помилка"), message: Text("Будь ласка, заповніть обов'язкові поля: ім'я, прізвище, телефон."), dismissButton: .default(Text("OK")))
            }
        }
    }
    private func saveChanges() {
        client.firstName = firstName
        client.lastName = lastName
        client.phone = phone
        client.email = email.isEmpty ? nil : email
        client.instagram = instagram.isEmpty ? nil : instagram
        client.birthDate = hasBirthDate ? birthDateValue : nil
        client.country = country
        client.city = city
        client.npAddress = npAddress
        client.comment = comment.isEmpty ? nil : comment
        client.photoData = photo?.jpegData(compressionQuality: 0.8)
        dismiss()
    }
}

struct AddVisitView: View {
    @Binding var client: Client
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date()
    @State private var procedure = ""
    @State private var showAlert = false
    var isFormValid: Bool {
        !procedure.trimmingCharacters(in: .whitespaces).isEmpty
    }
    var body: some View {
        NavigationView {
            Form {
                DatePicker("Дата візиту", selection: $date, displayedComponents: .date)
                TextField("Процедура *", text: $procedure)
            }
            .navigationTitle("Додати візит")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") {
                        if isFormValid {
                            saveVisit()
                        } else {
                            showAlert = true
                        }
                    }
                    .disabled(!isFormValid)
                }
            }
            .alert(isPresented: $showAlert) {
                Alert(title: Text("Помилка"), message: Text("Вкажіть назву процедури."), dismissButton: .default(Text("OK")))
            }
        }
    }
    private func saveVisit() {
        let newVisit = Visit(id: UUID(), date: date, procedure: procedure)
        client.visits.append(newVisit)
        // Сохранение будет выполнено через binding
        dismiss()
    }
}

struct VisitDetailView: View {
    let visit: Visit
    @State private var parsedDetails: [VisitDetail]?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let details = parsedDetails {
                ForEach(Array(details.enumerated()), id: \.offset) { index, detail in
                    VStack(alignment: .leading, spacing: 4) {
                        // 1. Процедура
                        HStack {
                            Text("1.")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)
                            Text(detail.procedureName)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)
                            Spacer()
                        }
                        
                        // 2. Подпроцедуры (если есть)
                        if !detail.subprocedures.isEmpty {
                            HStack {
                                Text("2.")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.primary)
                                Text(detail.subprocedures.joined(separator: ", "))
                                    .font(.subheadline)
                                    .foregroundColor(.primary)
                                Spacer()
                            }
                        }
                        
                        // 3. Препараты (если есть)
                        if !detail.preparations.isEmpty {
                            HStack {
                                Text("3.")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.primary)
                                Text(detail.preparations.joined(separator: ", "))
                                    .font(.subheadline)
                                    .foregroundColor(.primary)
                                Spacer()
                            }
                        }
                        
                        // 4. Количество единиц (если больше 1)
                        if detail.unitsCount > 1 {
                            HStack {
                                Text("4.")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.primary)
                                Text("Кількість одиниць: \(detail.unitsCount)")
                                    .font(.subheadline)
                                    .foregroundColor(.primary)
                                Spacer()
                            }
                        }
                    }
                    
                    if index < details.count - 1 {
                        Divider()
                            .padding(.vertical, 4)
                    }
                }
            } else {
                // Показываем простой текст пока идет парсинг
                Text(visit.procedure)
                    .font(.subheadline)
                    .foregroundColor(.primary)
            }
        }
        .padding(.vertical, 4)
        .onAppear {
            if parsedDetails == nil {
                // Парсим только один раз при появлении
                parsedDetails = VisitDetail.parse(from: visit.procedure)
            }
        }
    }
}

struct ClientDetailView: View {
    @Binding var client: Client
    @Environment(\.dismiss) private var dismiss
    @State private var showEdit = false
    @State private var showAddProduct = false
    @State private var visitsExpanded = false
    @State private var purchasesExpanded = false
    @State private var selectedVisitDate: Date? = nil
    
    // Кэш для оптимизации производительности
    @State private var cachedGroupedVisits: [Date: [Visit]]?
    @State private var cachedSortedVisitDates: [Date]?
    @State private var cachedSortedPurchases: [Purchase]?

    var body: some View {
        ZStack {
            ScrollView {
                mainContent
            }
            
            // Плавающая кнопка для редактирования
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    
                    Button(action: { showEdit = true }) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(gradient: Gradient(colors: [Color.blue, Color.blue.opacity(0.7)]), startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 56, height: 56)
                                .shadow(color: Color.blue.opacity(0.3), radius: 8, x: 0, y: 4)
                            Image(systemName: "pencil")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                    .padding(.trailing, 24)
                    .padding(.bottom, 32)
                    .accessibilityLabel("Редагувати клієнта")
                }
            }
        }
    }

    @ViewBuilder
    private var mainContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .center, spacing: 16) {
                // Стабильная фотография клиента - не перерисовывается при обновлениях кэша
                Group {
                    if let data = client.photoData, let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 80, height: 80)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.purple.opacity(0.2), lineWidth: 3))
                    } else if let url = client.photoURL {
                        AsyncImage(url: url) { image in
                            image.resizable()
                        } placeholder: {
                            ProgressView().scaledToFill()
                        }
                        .frame(width: 80, height: 80)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.purple.opacity(0.2), lineWidth: 3))
                    } else {
                        ZStack {
                            Circle()
                                .frame(width: 80, height: 80)
                                .foregroundColor(.gray.opacity(0.2))
                            Image(systemName: "person.crop.circle")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 48, height: 48)
                                .foregroundColor(.gray)
                        }
                    }
                }
                .id(client.id) // Стабильный ID для избежания пересоздания
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(client.firstName) \(client.lastName)")
                        .font(.title2).fontWeight(.bold)
                    Text(client.phone)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    if let lastVisitDate = cachedSortedVisitDates?.first {
                        Text("Останній візит: " + DateFormatterHelper.shared.format(lastVisitDate))
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    if let lastPurchaseDate = cachedSortedPurchases?.first?.date {
                        Text("Остання покупка: " + DateFormatterHelper.shared.format(lastPurchaseDate))
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
                Spacer()
            }
            .padding(.top)
            
            // Контакты
            Group {
                HStack {
                    Image(systemName: "phone")
                    Text(client.phone)
                }
                if let email = client.email {
                    HStack {
                        Image(systemName: "envelope")
                        Text(email)
                    }
                }
                if let instagram = client.instagram {
                    HStack {
                        Image(systemName: "camera")
                        Text(instagram)
                    }
                }
            }
            Divider()
            // Адрес
            Group {
                HStack {
                    Image(systemName: "globe")
                    Text("\(client.country), \(client.city)")
                }
                if !client.npAddress.isEmpty {
                    HStack {
                        Image(systemName: "shippingbox")
                        Text(client.npAddress)
                    }
                }
            }
            // Комментарий
            if let comment = client.comment, !comment.isEmpty {
                Text("Особливості: \(comment)")
                    .italic()
                    .foregroundColor(.secondary)
            }
            Divider()
            // История визитов (DisclosureGroup)
            DisclosureGroup(isExpanded: $visitsExpanded) {
                if client.visits.isEmpty {
                    Text("Візитів ще не було")
                        .foregroundColor(.secondary)
                } else {
                    if let groupedVisits = cachedGroupedVisits,
                       let sortedDates = cachedSortedVisitDates {
                        ForEach(sortedDates, id: \.self) { date in
                            DisclosureGroup(
                                isExpanded: Binding(
                                    get: { selectedVisitDate == date },
                                    set: { isExpanded in
                                        selectedVisitDate = isExpanded ? date : nil
                                    }
                                )
                            ) {
                                let visitsForDate = groupedVisits[date] ?? []
                                ForEach(visitsForDate, id: \.id) { visit in
                                    VisitDetailView(visit: visit)
                                        .padding(.leading, 8)
                                }
                            } label: {
                                Text(DateFormatterHelper.shared.format(date))
                                    .font(.subheadline)
                                    .foregroundColor(.primary)
                            }
                        }
                    } else {
                        ProgressView()
                            .onAppear {
                                updateVisitsCache()
                            }
                    }
                }
            } label: {
                Text("Історія візитів")
                    .font(.headline)
            }
            // История покупок (DisclosureGroup)
            DisclosureGroup(isExpanded: $purchasesExpanded) {
                if client.purchases.isEmpty {
                    Text("Покупок ще не було")
                        .foregroundColor(.secondary)
                } else {
                    if let sortedPurchases = cachedSortedPurchases {
                        ForEach(sortedPurchases) { purchase in
                            HStack {
                                Text(DateFormatterHelper.shared.format(purchase.date))
                                    .font(.subheadline)
                                Spacer()
                                Text(purchase.item)
                                    .font(.subheadline)
                                Text("\(Int(purchase.amount)) грн")
                                    .font(.subheadline)
                                    .foregroundColor(.green)
                            }
                        }
                    } else {
                        ProgressView()
                            .onAppear {
                                updatePurchasesCache()
                            }
                    }
                }
            } label: {
                Text("Історія покупок")
                    .font(.headline)
            }

        }
        .padding()
        .sheet(isPresented: $showEdit) {
            EditClientView(client: $client)
        }
        .onAppear {
            // Инициализируем кэш только при первом появлении
            if cachedGroupedVisits == nil {
                updateVisitsCache()
            }
            if cachedSortedPurchases == nil {
                updatePurchasesCache()
            }
        }
        .onChange(of: client.visits) {
            updateVisitsCache()
        }
        .onChange(of: client.purchases) {
            updatePurchasesCache()
        }
    }
    
    private func updateVisitsCache() {
        // Проверяем, нужно ли обновлять кэш
        let currentVisitsCount = client.visits.count
        if let existingGrouped = cachedGroupedVisits,
           existingGrouped.values.flatMap({ $0 }).count == currentVisitsCount {
            return // Кэш актуальный, не обновляем
        }
        
        Task {
            let sortedVisits = client.visits.sorted(by: { $0.date > $1.date })
            let grouped = Dictionary(grouping: sortedVisits) { visit in
                Calendar.current.startOfDay(for: visit.date)
            }
            let sortedDates = grouped.keys.sorted(by: >)
            
            // Плавное обновление без резких изменений UI
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.2)) {
                    cachedGroupedVisits = grouped
                    cachedSortedVisitDates = sortedDates
                }
            }
        }
    }
    
    private func updatePurchasesCache() {
        // Проверяем, нужно ли обновлять кэш
        if let existingPurchases = cachedSortedPurchases,
           existingPurchases.count == client.purchases.count {
            return // Кэш актуальный, не обновляем
        }
        
        Task {
            let sorted = client.purchases.sorted(by: { $0.date > $1.date })
            
            // Плавное обновление без резких изменений UI
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.2)) {
                    cachedSortedPurchases = sorted
                }
            }
        }
    }
    

}

struct AddPurchaseView: View {
    @Binding var client: Client
    @Binding var purchases: [Purchase]
    let products: [Product]
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date()
    @State private var selectedProductId: UUID? = nil
    @State private var amount = ""
    @State private var showAlert = false
    var isFormValid: Bool {
        selectedProductId != nil && Double(amount) != nil
    }
    var selectedProduct: Product? {
        products.first { $0.id == selectedProductId }
    }
    var body: some View {
        NavigationView {
            Form {
                DatePicker("Дата покупки", selection: $date, displayedComponents: .date)
                Picker("Товар *", selection: $selectedProductId) {
                    Text("Оберіть товар").tag(UUID?.none)
                    ForEach(products) { product in
                        Text(product.name).tag(Optional(product.id))
                    }
                }
                .onChange(of: selectedProductId) { _, newValue in
                    if let product = products.first(where: { $0.id == newValue }) {
                        amount = String(format: "%.2f", product.sellingPrice)
                    }
                }
                TextField("Сума *", text: $amount)
                    .keyboardType(.decimalPad)
            }
            .navigationTitle("Додати покупку")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") {
                        if isFormValid {
                            savePurchase()
                        } else {
                            showAlert = true
                        }
                    }
                    .disabled(!isFormValid)
                }
            }
            .alert(isPresented: $showAlert) {
                Alert(title: Text("Помилка"), message: Text("Оберіть товар і суму."), dismissButton: .default(Text("OK")))
            }
        }
    }
    private func savePurchase() {
        guard let product = selectedProduct else { return }
        let newPurchase = Purchase(id: UUID(), date: date, item: product.name, amount: Double(amount) ?? 0)
        purchases.append(newPurchase)
        dismiss()
    }
}

struct ClientsView: View {
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    
    var body: some View {
        NavigationView {
            ZStack {
                VStack(spacing: 0) {
                    SearchBar(text: $clientsViewModel.searchText, placeholder: "Пошук клієнта...")
                        .padding(.horizontal)
                        .padding(.top)
                    LoadingStateView(
                        state: clientsViewModel.loadingState,
                        onRetry: {
                            clientsViewModel.retryLoading()
                        }
                    ) {
                        if clientsViewModel.filteredClients.isEmpty {
                            VStack {
                                Spacer()
                                EmptyStateView(
                                    systemImage: "person.3",
                                    title: "Клієнтів не знайдено",
                                    message: "Додайте першого клієнта або змініть пошук",
                                    buttonTitle: nil,
                                    buttonAction: nil
                                )
                                Spacer()
                            }
                        } else {
                            List(clientsViewModel.filteredClients, id: \.id) { client in
                                Button(action: {
                                    clientsViewModel.selectedClient = client
                                }) {
                                    ClientRowView(client: client)
                                }
                                .buttonStyle(PlainButtonStyle())
                                .id(client.id) // Стабильная идентификация для оптимизации
                            }
                            .listStyle(PlainListStyle())
                            .scrollContentBackground(.hidden) // Для iOS 16+
                            .refreshable {
                                await clientsViewModel.refresh()
                            }
                        }
                    }
                }
                // FAB — плавающая кнопка
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button(action: { clientsViewModel.showingAddClient = true }) {
                            ZStack {
                                Circle()
                                    .fill(LinearGradient(gradient: Gradient(colors: [Color.blue, Color.blue.opacity(0.7)]), startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 56, height: 56)
                                    .shadow(color: Color.blue.opacity(0.3), radius: 8, x: 0, y: 4)
                                Image(systemName: "plus")
                                    .font(.system(size: 28, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                        .padding(.trailing, 24)
                        .padding(.bottom, 32)
                        .accessibilityLabel("Додати клієнта")
                    }
                }
            }
            .sheet(isPresented: $clientsViewModel.showingAddClient) {
                AddClientView(clients: $clientsViewModel.clients) { _ in 
                    clientsViewModel.saveClients() // Сохраняем при добавлении клиента
                }
            }
            .sheet(item: $clientsViewModel.selectedClient) { client in
                if let index = clientsViewModel.clients.firstIndex(where: { $0.id == client.id }) {
                    NavigationStack {
                        ClientDetailView(client: $clientsViewModel.clients[index])
                    }
                } else {
                    Text("Клієнт не знайдений")
                }
            }
            .onAppear {
                clientsViewModel.loadClientsIfNeeded()
            }
        }
    }
}

// MARK: - Client Row Component
struct ClientRowView: View {
    let client: Client
    
    var body: some View {
        HStack(spacing: 16) {
            // Оптимизированная фотография клиента
            ClientPhotoView(photoData: client.photoData, photoURL: client.photoURL)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(client.fullName)
                    .font(.headline)
                    .foregroundColor(.primary)
                Text(client.phone)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                // Используем кэшированные свойства вместо сортировки
                if let lastVisit = client.lastVisit {
                    Text("Останній візит: " + DateFormatterHelper.shared.format(lastVisit))
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
                if let lastPurchase = client.lastPurchase {
                    Text("Остання покупка: " + DateFormatterHelper.shared.format(lastPurchase))
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Client Photo Component  
struct ClientPhotoView: View {
    let photoData: Data?
    let photoURL: URL?
    
    var body: some View {
        Group {
            if let data = photoData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.purple.opacity(0.2), lineWidth: 2))
            } else if let url = photoURL {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    ProgressView()
                }
                .frame(width: 44, height: 44)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.purple.opacity(0.2), lineWidth: 2))
            } else {
                ZStack {
                    Circle()
                        .fill(Color.gray.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: "person.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.gray)
                }
                .overlay(Circle().stroke(Color.purple.opacity(0.2), lineWidth: 2))
            }
        }
    }
}

// DateFormatterHelper перенесен в Services/Utilities.swift

#Preview {
    ClientsView()
        .environmentObject(ClientsViewModel())
} 