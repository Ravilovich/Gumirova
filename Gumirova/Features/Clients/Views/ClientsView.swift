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
            Form {
                // Секція фото
                Section {
                    HStack {
                        Spacer()
                        Button(action: { showImagePicker = true }) {
                            if let photo = photo {
                                Image(uiImage: photo)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 90, height: 90)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color(.systemGray4), lineWidth: 2))
                            } else {
                                ZStack {
                                    Circle()
                                        .fill(Color(.systemGray6))
                                        .frame(width: 90, height: 90)
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 32))
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                        .sheet(isPresented: $showImagePicker) {
                            ImagePicker(selectedImage: $photo)
                        }
                        Spacer()
                    }
                }
                
                // Секція основної інформації
                Section("Основна інформація") {
                    TextField("Ім'я", text: $firstName)
                        .textInputAutocapitalization(.words)
                    TextField("Прізвище", text: $lastName)
                        .textInputAutocapitalization(.words)
                    TextField("Телефон", text: $phone)
                        .keyboardType(.phonePad)
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                    TextField("Instagram", text: $instagram)
                        .textInputAutocapitalization(.never)
                }
                
                // Секція додаткової інформації
                Section("Додаткова інформація") {
                    Toggle("Вказати дату народження", isOn: $hasBirthDate)
                    if hasBirthDate {
                        DatePicker("Дата народження", selection: $birthDateValue, displayedComponents: .date)
                            .datePickerStyle(.compact)
                    }
                    TextField("Країна", text: $country)
                        .textInputAutocapitalization(.words)
                    TextField("Місто", text: $city)
                        .textInputAutocapitalization(.words)
                    TextField("Адреса НП", text: $npAddress)
                        .textInputAutocapitalization(.words)
                }
                
                // Секція коментарів
                Section("Коментар") {
                    TextField("Коментар", text: $comment, axis: .vertical)
                        .lineLimit(3...6)
                        .textInputAutocapitalization(.sentences)
                }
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
                TextField("Услуга *", text: $procedure)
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
                Alert(title: Text("Помилка"), message: Text("Вкажіть назву услуги."), dismissButton: .default(Text("OK")))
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
                        // 1. Услуга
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
                        
                        // 2. Подуслуги (если есть)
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
    private var clientPhotoView: some View {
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
                SwiftUI.ProgressView()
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
    
    @ViewBuilder
    private var clientInfoView: some View {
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
    }
    

    
    @ViewBuilder
    private var contactsSection: some View {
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
    }
    
    @ViewBuilder
    private var addressSection: some View {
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
    }
    
    @ViewBuilder
    private var commentSection: some View {
        if let comment = client.comment, !comment.isEmpty {
            Text("Особливості: \(comment)")
                .italic()
                .foregroundColor(.secondary)
        }
    }
    
    @ViewBuilder
    private var visitsSection: some View {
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
                    SwiftUI.ProgressView()
                        .onAppear {
                            updateVisitsCache()
                        }
                }
            }
        } label: {
            Text("Історія візитів")
                .font(.headline)
        }
    }
    
    @ViewBuilder
    private var headerSection: some View {
        HStack(alignment: .center, spacing: 16) {
            clientPhotoView
            clientInfoView
            Spacer()
        }
        .padding(.top)
    }
    
    @ViewBuilder
    private var purchasesSection: some View {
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
                            Text(purchase.products.first?.name ?? "Товар")
                                .font(.subheadline)
                            Text("\(Int(purchase.totalPrice)) грн")
                                .font(.subheadline)
                                .foregroundColor(.green)
                        }
                    }
                } else {
                    SwiftUI.ProgressView()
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
    
    @ViewBuilder
    private var mainContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            headerSection
            
            contactsSection
            Divider()
            addressSection
            commentSection
            Divider()
            visitsSection
            purchasesSection
            
            // Остатки препаратов
            ClientDrugBalancesView(client: client)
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
        let newPurchase = Purchase(
            id: UUID(),
            date: date,
            products: [product],
            totalPrice: Double(amount) ?? 0,
            paymentMethod: "Готівка",
            notes: nil
        )
        purchases.append(newPurchase)
        dismiss()
    }
}

struct ClientsView: View {
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @State private var editingClient: Client? = nil
    @State private var showDeleteAlert = false
    @State private var clientToDelete: Client? = nil
    
    var body: some View {
        GeometryReader { geometry in
            NavigationView {
                ZStack(alignment: .bottomTrailing) {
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
                                    EmptyStateView.clientsEmpty(buttonAction: {
                                        clientsViewModel.showingAddClient = true
                                    })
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
                                    // 🔥 ДОБАВЛЯЕМ SWIPE ACTIONS
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        Button(role: .destructive) {
                                            clientToDelete = client
                                            showDeleteAlert = true
                                        } label: {
                                            Label("Видалити", systemImage: "trash")
                                        }
                                        
                                        Button {
                                            editingClient = client
                                        } label: {
                                            Label("Редагувати", systemImage: "pencil")
                                        }
                                        .tint(.blue)
                                    }
                                }
                                .listStyle(PlainListStyle())
                                .scrollContentBackground(.hidden) // Для iOS 16+
                                .padding(.bottom, geometry.safeAreaInsets.bottom + 96)
                                .refreshable {
                                    await clientsViewModel.refresh()
                                }
                            }
                        }
                    }
                    
                    // FAB — всегда доступна для добавления клиента
                    Button(action: { clientsViewModel.showingAddClient = true }) {
                        Image(systemName: "plus")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 56, height: 56)
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(AppTheme.Colors.primaryGradient)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(Color.white.opacity(0.3), lineWidth: 1)
                    )
                    .shadow(color: AppTheme.Colors.primary.opacity(0.35), radius: 14, x: 0, y: 8)
                    .padding(.trailing, 20)
                    .padding(.bottom, geometry.safeAreaInsets.bottom + 24)
                    .accessibilityLabel("Додати клієнта")
                }
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .sheet(isPresented: $clientsViewModel.showingAddClient) {
                    AddClientView()
                        .environmentObject(clientsViewModel)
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
                // 🔥 НОВЫЕ SHEETS ДЛЯ РЕДАКТИРОВАНИЯ
                .sheet(item: $editingClient) { client in
                    if let index = clientsViewModel.clients.firstIndex(where: { $0.id == client.id }) {
                        NavigationStack {
                            EditClientView(client: $clientsViewModel.clients[index])
                        }
                    }
                }
                // 🔥 ALERT ДЛЯ ПОДТВЕРЖДЕНИЯ УДАЛЕНИЯ
                .alert("Видалити клієнта", isPresented: $showDeleteAlert) {
                    Button("Видалити", role: .destructive) {
                        if let client = clientToDelete {
                            Task {
                                await clientsViewModel.deleteClient(client)
                            }
                        }
                    }
                    Button("Скасувати", role: .cancel) { }
                } message: {
                    if let client = clientToDelete {
                        Text("Ви впевнені, що хочете видалити клієнта \(client.fullName)?")
                    }
                }
                .onAppear {
                    clientsViewModel.loadClientsIfNeeded()
                }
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
                SwiftUI.ProgressView()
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

// DateFormatterHelper перенесен в Services/Utilities.swift

#Preview {
    ClientsView()
        .environmentObject(ClientsViewModel())
}

// MARK: - Client Drug Balances View

struct ClientDrugBalancesView: View {
    let client: Client
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var balancesExpanded = false
    
    private var clientBalances: [ClientDrugBalance] {
        adminViewModel.getClientActiveBalances(clientId: client.id)
    }
    
    private var expiredBalances: [ClientDrugBalance] {
        adminViewModel.clientDrugBalances.filter { 
            $0.clientId == client.id && $0.isExpired && $0.isActive && $0.remainingUnits > 0 
        }
    }
    
    private var expiringSoonBalances: [ClientDrugBalance] {
        adminViewModel.clientDrugBalances.filter { 
            $0.clientId == client.id && $0.daysUntilExpiry <= 7 && $0.daysUntilExpiry > 0 && 
            $0.isActive && $0.remainingUnits > 0 
        }
    }
    
    var body: some View {
        DisclosureGroup(isExpanded: $balancesExpanded) {
            if clientBalances.isEmpty && expiredBalances.isEmpty {
                Text("Остатків препаратів немає")
                    .foregroundColor(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    // Активные остатки
                    if !clientBalances.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Активні остатки")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)
                            
                            ForEach(clientBalances) { balance in
                                ClientDrugBalanceRowView(balance: balance)
                                    .environmentObject(adminViewModel)
                            }
                        }
                    }
                    
                    // Остатки с истекающим сроком
                    if !expiringSoonBalances.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Закінчується термін придатності")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.orange)
                            
                            ForEach(expiringSoonBalances) { balance in
                                ClientDrugBalanceRowView(balance: balance)
                                    .environmentObject(adminViewModel)
                            }
                        }
                    }
                    
                    // Просроченные остатки
                    if !expiredBalances.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Прострочені остатки")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.red)
                            
                            ForEach(expiredBalances) { balance in
                                ClientDrugBalanceRowView(balance: balance)
                                    .environmentObject(adminViewModel)
                            }
                        }
                    }
                }
            }
        } label: {
            HStack {
                Text("Остатки препаратів")
                    .font(.headline)
                
                Spacer()
                
                if !clientBalances.isEmpty {
                    Text("\(clientBalances.count)")
                        .font(.caption)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.blue)
                        .cornerRadius(10)
                }
            }
        }
    }
}

// MARK: - Client Drug Balance Row View

struct ClientDrugBalanceRowView: View {
    let balance: ClientDrugBalance
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var showingUseDialog = false
    @State private var showingDisposeDialog = false
    @State private var useAmount = ""
    
    private var stockItem: StockItem? {
        adminViewModel.getStockItem(by: balance.stockItemId)
    }
    
    private var remainingPercentage: Double {
        guard balance.purchasedUnits > 0 else { return 0 }
        return (balance.remainingUnits / balance.purchasedUnits) * 100
    }
    
    private var progressColor: Color {
        if balance.isExpired {
            return .red
        } else if balance.daysUntilExpiry <= 7 {
            return .orange
        } else if remainingPercentage < 25 {
            return .yellow
        } else {
            return .green
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(stockItem?.name ?? "Невідомий препарат")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Text("Залишок: \(String(format: "%.1f", balance.remainingUnits)) з \(String(format: "%.1f", balance.purchasedUnits)) \(stockItem?.unitType.displayName ?? "од.")")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("₴\(Int(balance.purchasePrice))")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    
                    Text("\(balance.daysUntilExpiry) дн.")
                        .font(.caption)
                        .foregroundColor(balance.isExpired ? .red : balance.daysUntilExpiry <= 7 ? .orange : .secondary)
                }
            }
            
            // Прогресс бар
            SwiftUI.ProgressView(value: remainingPercentage / 100)
                .progressViewStyle(LinearProgressViewStyle(tint: progressColor))
                .scaleEffect(x: 1, y: 1.5, anchor: .center)
            
            // Заметки
            if !balance.notes.isEmpty {
                Text(balance.notes)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
            }
            
            // Кнопки действий
            HStack(spacing: 12) {
                Button("Використати") {
                    showingUseDialog = true
                }
                .buttonStyle(.bordered)
                .disabled(balance.remainingUnits <= 0 || balance.isExpired)
                
                if balance.isExpired {
                    Button("Утилізувати") {
                        showingDisposeDialog = true
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                }
                
                Spacer()
                
                Text("Куплено: \(DateFormatterHelper.shared.format(balance.purchaseDate))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .alert("Використати препарат", isPresented: $showingUseDialog) {
            TextField("Кількість", text: $useAmount)
                .keyboardType(.decimalPad)
            Button("Використати") {
                if let amount = Double(useAmount), amount > 0 {
                    adminViewModel.useClientDrugBalance(
                        balanceId: balance.id,
                        unitsUsed: amount,
                        reason: "Використання на услугі"
                    )
                    useAmount = ""
                }
            }
            Button("Скасувати", role: .cancel) { }
        } message: {
            Text("Вкажіть кількість препарату для використання (максимум: \(String(format: "%.1f", balance.remainingUnits)))")
        }
        .alert("Утилізувати препарат", isPresented: $showingDisposeDialog) {
            Button("Утилізувати", role: .destructive) {
                adminViewModel.disposeExpiredBalance(
                    balanceId: balance.id,
                    reason: "Закінчився термін придатності"
                )
            }
            Button("Скасувати", role: .cancel) { }
        } message: {
            Text("Ви впевнені, що хочете утилізувати цей препарат? Цю дію не можна буде скасувати.")
        }
    }
} 
