//
//  AddAppointmentView.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI

struct IdentifiableUUID: Identifiable, Equatable {
    let id: UUID
    init(_ id: UUID) { self.id = id }
}

struct AddAppointmentView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var appointments: [Appointment]
    let clients: [String]
    var preselectedDate: Date? = nil
    var preselectedStart: Date? = nil
    var preselectedEnd: Date? = nil
    @EnvironmentObject var adminViewModel: AdminViewModel
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var appointmentsViewModel: AppointmentsViewModel
    
    // Форма данные
    @State private var selectedClient = ""
    @State private var selectedDate = Date()
    @State private var startTime = Date()
    @State private var endTime = Date()

    @State private var amount = 0.0
    @State private var prepayment = 0.0
    @State private var selectedAddress = ""
    @State private var comment = ""
    @State private var sendNotification = true
    
    // Поиск клиентов
    @State private var searchText = ""
    @State private var showingClientSearch = false
    
    @State private var showAddClient = false
    @State private var newClientName = ""
    
    @State private var showUnitsPicker: IdentifiableUUID? = nil
    
    @State private var selectedProcedures: [NewAppointmentProcedure] = [NewAppointmentProcedure()]

    
    // Удаляем хардкодированный массив адресов - будем использовать adminViewModel.zones
    
    init(appointments: Binding<[Appointment]>, clients: [String], preselectedDate: Date? = nil, preselectedStart: Date? = nil, preselectedEnd: Date? = nil) {
        _appointments = appointments
        self.clients = clients
        self.preselectedDate = preselectedDate
        self.preselectedStart = preselectedStart
        self.preselectedEnd = preselectedEnd
        if clients.count == 1 {
            _selectedClient = State(initialValue: clients[0])
        }
        if let d = preselectedDate {
            _selectedDate = State(initialValue: d)
        }
        if let s = preselectedStart {
            _startTime = State(initialValue: s)
        }
        if let e = preselectedEnd {
            _endTime = State(initialValue: e)
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                // Секция клиента
                Section("Клієнт") {
                    HStack {
                        Text(selectedClient.isEmpty ? "Оберіть клієнта" : selectedClient)
                            .foregroundColor(selectedClient.isEmpty ? .secondary : .primary)
                        Spacer()
                        Button("Змінити") {
                            showingClientSearch = true
                        }
                        .foregroundColor(.blue)
                    }
                }
                
                // Секция даты и времени
                Section("Дата та час") {
                    DatePicker("Дата процедури", selection: $selectedDate, displayedComponents: .date)
                        .datePickerStyle(CompactDatePickerStyle())
                    
                    DatePicker("Час початку", selection: $startTime, displayedComponents: .hourAndMinute)
                        .datePickerStyle(CompactDatePickerStyle())
                    
                    DatePicker("Час закінчення", selection: $endTime, displayedComponents: .hourAndMinute)
                        .datePickerStyle(CompactDatePickerStyle())
                }
                
                procedureSection
                
                // Секция суммы
                Section("Сума") {
                    HStack {
                        Text("Вартість:")
                        Spacer()
                        Text("\(Int(calculatedAmount))")
                            .foregroundColor(.blue)
                            .fontWeight(.semibold)
                        Text("грн")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Передоплата:")
                        Spacer()
                        TextField("0", value: $prepayment, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                        Text("грн")
                            .foregroundColor(.secondary)
                    }
                }
                
                // Секция адреса
                Section("Адреса") {
                    Picker("Кабінет", selection: $selectedAddress) {
                        Text("Оберіть кабінет").tag("")
                        ForEach(adminViewModel.zones.filter { $0.isActive }, id: \.id) { zone in
                            Text(zone.name).tag(zone.name)
                        }
                    }
                }
                
                // Секция комментария
                Section("Коментар") {
                    TextField("Додаткові нотатки...", text: $comment, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                // Секция уведомлений
                Section {
                    Toggle("Надіслати сповіщення", isOn: $sendNotification)
                }
            }
            .navigationTitle("Новий запис")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        createAppointment()
                    }) {
                        Text("Створити запис")
                            .fontWeight(.semibold)
                            .foregroundColor(isFormValid ? Color.blue : Color.gray)
                    }
                    .disabled(!isFormValid)
                }
            }
            .sheet(isPresented: $showingClientSearch) {
                ClientSearchView(selectedClient: $selectedClient, clients: clients, showAddClient: $showAddClient)
            }
            .sheet(isPresented: $showAddClient) {
                AddClientView(clients: $clientsViewModel.clients) { newClient in
                    // После добавления клиента — выбрать его
                    selectedClient = newClient.firstName + " " + newClient.lastName
                    // Сохраняем изменения в клиентах
                    clientsViewModel.saveClients()
                    showAddClient = false
                }
            }
            .onAppear {
                // Выбираем первый активный кабинет если адрес не выбран
                if selectedAddress.isEmpty {
                    selectedAddress = adminViewModel.zones.first(where: { $0.isActive })?.name ?? ""
                }
            }
        }
    }
    
    // Вычисляемое свойство для автоматического расчета стоимости
    private var calculatedAmount: Double {
        var total = 0.0
        
        for procedureItem in selectedProcedures {
            if procedureItem.isComplete {
                total += procedureItem.totalPrice
            }
        }
        
        return total
    }
    
    private var isFormValid: Bool {
        !selectedClient.isEmpty &&
        !selectedProcedures.isEmpty &&
        selectedProcedures.allSatisfy { $0.isComplete } &&
        !selectedAddress.isEmpty &&
        endTime > startTime
    }
    
    private func createAppointment() {
        let newAppointment = Appointment(
            clientName: selectedClient,
            date: selectedDate,
            startTime: combineDateAndTime(date: selectedDate, time: startTime),
            endTime: combineDateAndTime(date: selectedDate, time: endTime),
            amount: calculatedAmount,
            prepayment: prepayment,
            address: selectedAddress,
            comment: comment,
            sendNotification: sendNotification,
            procedures: selectedProcedures
        )
        appointments.append(newAppointment)
        
        // Добавляем визит в историю клиента
        addVisitToClient()
        
        // Сохраняем изменения
        appointmentsViewModel.saveAppointments()
        clientsViewModel.saveClients()
        
        dismiss()
    }
    
    private func addVisitToClient() {
        // Находим клиента по имени - безопасно через guard
        guard let clientIndex = clientsViewModel.clients.firstIndex(where: { "\($0.firstName) \($0.lastName)" == selectedClient }),
              clientIndex < clientsViewModel.clients.count else { 
            print("⚠️ Client not found or index out of range: \(selectedClient)")
            return 
        }
        
        // Формируем детальную информацию о процедуре
        let procedureDetails = formatProcedureDetails()
        
        // Создаем новый визит
        let newVisit = Visit(
            id: UUID(),
            date: combineDateAndTime(date: selectedDate, time: startTime),
            procedure: procedureDetails
        )
        
        // Безопасно добавляем визит к клиенту
        if clientIndex < clientsViewModel.clients.count {
            clientsViewModel.clients[clientIndex].visits.append(newVisit)
            
            // Автоматическое списание препаратов со склада для нового визита
            autoConsumeStockForProcedures(clientId: clientsViewModel.clients[clientIndex].id, visitId: newVisit.id)
        }
    }
    
    // Автоматическое списание препаратов со склада
    private func autoConsumeStockForProcedures(clientId: UUID, visitId: UUID) {
        for procedureItem in selectedProcedures {
            guard procedureItem.isComplete else { continue }
            
            for zoneWithPrep in procedureItem.selectedZones where zoneWithPrep.isComplete {
                guard let preparation = zoneWithPrep.selectedPreparation else { continue }
                
                // Определяем количество единиц для списания
                let unitsToConsume = procedureItem.selectedCategory?.usesUnits == true ? zoneWithPrep.unitsCount : 1
                
                // Автоматически списываем препарат со склада
                adminViewModel.autoConsumeForProcedure(
                    preparation: preparation,
                    unitsUsed: unitsToConsume,
                    clientId: clientId,
                    visitId: visitId
                )
            }
        }
    }
    
    private func formatProcedureDetails() -> String {
        var details: [String] = []
        
        for procedureItem in selectedProcedures {
            guard procedureItem.isComplete else { continue }
            let category = procedureItem.categoryName
            for zoneWithPrep in procedureItem.selectedZones where zoneWithPrep.isComplete {
                var info = "\(category) - \(zoneWithPrep.zoneName)"
                info += " [Препарат: \(zoneWithPrep.preparationName)]"
                if procedureItem.selectedCategory?.usesUnits == true && zoneWithPrep.unitsCount > 1 {
                    info += " ×\(zoneWithPrep.unitsCount)"
                }
                details.append(info)
            }
        }
        return details.isEmpty ? "Процедура" : details.joined(separator: "; ")
    }
    
    private func combineDateAndTime(date: Date, time: Date) -> Date {
        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: date)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: time)
        
        var combinedComponents = DateComponents()
        combinedComponents.year = dateComponents.year
        combinedComponents.month = dateComponents.month
        combinedComponents.day = dateComponents.day
        combinedComponents.hour = timeComponents.hour
        combinedComponents.minute = timeComponents.minute
        
        return calendar.date(from: combinedComponents) ?? date
    }
    

    
    private var procedureSection: some View {
        Section("Процедури") {
            procedureSectionContent
        }
    }
    
    @ViewBuilder
    private var procedureSectionContent: some View {
        ForEach($selectedProcedures, id: \.id) { $item in
            NewProcedureBlockView(
                item: $item,
                adminViewModel: adminViewModel,
                showUnitsPicker: $showUnitsPicker
            )
        }
        .onDelete { indexSet in
            // Удаление свайпом - только если процедур больше одной
            if selectedProcedures.count > 1 && !indexSet.isEmpty {
                // Проверяем что все индексы корректны
                let validIndices = indexSet.filter { $0 < selectedProcedures.count }
                if !validIndices.isEmpty {
                    selectedProcedures.remove(atOffsets: IndexSet(validIndices))
                }
            }
        }
        Button(action: { addEmptyProcedure() }) {
            Label("Додати процедуру", systemImage: "plus")
        }
    }
    
    private func addEmptyProcedure() {
        selectedProcedures.append(NewAppointmentProcedure())
    }
}

// MARK: - Client Search View
struct ClientSearchView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedClient: String
    let clients: [String]
    @State private var searchText = ""
    @Binding var showAddClient: Bool
    
    var filteredClients: [String] {
        if searchText.isEmpty {
            return clients
        } else {
            return clients.filter { $0.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Список клиентов с первым элементом 'Додати клієнта' и поиском
                List {
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.gray)
                        TextField("Пошук клієнтів...", text: $searchText)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                    }
                    Button(action: {
                        showAddClient = true
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(.blue)
                            Text("Додати клієнта")
                                .foregroundColor(.blue)
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    ForEach(filteredClients, id: \.self) { client in
                        Button(action: {
                            selectedClient = client
                            dismiss()
                        }) {
                            HStack {
                                Text(client)
                                    .foregroundColor(.primary)
                                Spacer()
                                if selectedClient == client {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Оберіть клієнта")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Скасувати") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// Новый экран для выбора подпроцедур с чекбоксами
struct SubprocedureMultiSelectView: View {
    let allSubprocedures: [Subprocedure]
    @Binding var selected: [Subprocedure]
    var body: some View {
        List {
            ForEach(allSubprocedures, id: \.id) { sub in
                MultipleSelectionRow(title: sub.name, isSelected: selected.contains(where: { $0.id == sub.id })) {
                    if let idx = selected.firstIndex(where: { $0.id == sub.id }),
                       idx < selected.count {
                        selected.remove(at: idx)
                    } else {
                        selected.append(sub)
                    }
                }
            }
        }
        .navigationTitle("Підпроцедури")
    }
}

struct MultipleSelectionRow: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundColor(.blue)
                }
            }
        }
    }
}

struct NewProcedureBlockView: View {
    @Binding var item: NewAppointmentProcedure
    var adminViewModel: AdminViewModel
    @Binding var showUnitsPicker: IdentifiableUUID?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Шаг 1: Выбор категории
            categorySelectionSection
            
            // Шаг 2: Выбор зон (если категория выбрана)
            if let category = item.selectedCategory {
                zoneSelectionSection(category: category)
            }
            
            // Шаг 3: Для каждой выбранной зоны — выбор препарата и количества единиц
            ForEach($item.selectedZones) { $zoneWithPrep in
                zonePreparationSection(zoneWithPrep: $zoneWithPrep)
            }
            
            // Показываем итоговую стоимость если есть выбранные зоны и препараты
            if item.isComplete {
                totalPriceSection
            }
        }
        .padding(.vertical, 8)
        .onChange(of: item.selectedCategory?.id) { oldValue, newValue in
            // Сбросить выбранные зоны при смене категории
            item.selectedZones = []
        }
        .sheet(item: $showUnitsPicker) { id in
            if let index = item.selectedZones.firstIndex(where: { $0.id == id.id }) {
                VStack {
                    Text("Оберіть кількість одиниць")
                        .font(.headline)
                        .padding(.top)
                    Picker("Кількість одиниць", selection: $item.selectedZones[index].unitsCount) {
                        ForEach(1...100, id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.wheel)
                    Button("Готово") {
                        showUnitsPicker = nil
                    }
                    .padding()
                    .buttonStyle(.borderedProminent)
                }
                .presentationDetents([.medium])
            }
        }
    }
    
    private var categorySelectionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "1.circle.fill")
                    .foregroundColor(.blue)
                Text("Категорія процедури")
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            Menu {
                ForEach(adminViewModel.procedureCategories.filter { $0.isActive }, id: \.id) { category in
                    Button {
                        item.selectedCategory = category
                    } label: {
                        Text(category.name)
                            .foregroundColor(.black)
                    }
                }
            } label: {
                HStack {
                    Text(item.categoryName)
                        .foregroundColor(item.selectedCategory == nil ? .secondary : .primary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .foregroundColor(.gray)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }
        }
    }
    
    private func zoneSelectionSection(category: ProcedureCategory) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "2.circle.fill")
                    .foregroundColor(.green)
                Text("Зона обробки")
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            Menu {
                ForEach(category.zones) { zone in
                    Button {
                        if let existingIndex = item.selectedZones.firstIndex(where: { $0.zone.id == zone.id }) {
                            // Зона уже выбрана - убираем её
                            item.selectedZones.remove(at: existingIndex)
                        } else {
                            // Зона не выбрана - добавляем её
                            item.selectedZones.append(SelectedZoneWithPrep(zone: zone))
                        }
                    } label: {
                        HStack {
                            Text(zone.name)
                                .foregroundColor(.black)
                            Spacer()
                            if item.selectedZones.contains(where: { $0.zone.id == zone.id }) {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                            Text("(\(zone.baseDuration) хв)")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                    }
                }
            } label: {
                HStack {
                    VStack(alignment: .leading) {
                        if item.selectedZones.isEmpty {
                            Text("Оберіть зону")
                                .foregroundColor(.secondary)
                        } else {
                            Text("\(item.selectedZones.count) зон(и) обрано")
                                .foregroundColor(.primary)
                            Text(item.selectedZones.map { $0.zone.name }.joined(separator: ", "))
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .foregroundColor(.gray)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }
        }
    }
    
    private func zonePreparationSection(zoneWithPrep: Binding<SelectedZoneWithPrep>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            HStack {
                Image(systemName: "3.circle.fill")
                    .foregroundColor(.orange)
                Text("Препарат для зони: \(zoneWithPrep.wrappedValue.zone.name)")
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            Menu {
                ForEach(zoneWithPrep.wrappedValue.zone.preparations, id: \.id) { preparation in
                    Button {
                        zoneWithPrep.selectedPreparation.wrappedValue = preparation
                    } label: {
                        VStack(alignment: .leading) {
                            Text(preparation.name)
                                .foregroundColor(.black)
                            HStack {
                                Text("\(Int(preparation.sellingPrice)) грн")
                                    .font(.caption)
                                    .foregroundColor(.green)
                                if !preparation.volume.isEmpty {
                                    Text(preparation.volume)
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    VStack(alignment: .leading) {
                        Text(zoneWithPrep.wrappedValue.preparationName)
                            .foregroundColor(zoneWithPrep.selectedPreparation.wrappedValue == nil ? .secondary : .primary)
                        if let preparation = zoneWithPrep.selectedPreparation.wrappedValue {
                            HStack {
                                Text("\(Int(preparation.sellingPrice)) грн")
                                    .font(.caption)
                                    .foregroundColor(.green)
                                if !preparation.volume.isEmpty {
                                    Text(preparation.volume)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .foregroundColor(.gray)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }
            // Количество единиц (если категория поддерживает)
            if item.selectedCategory?.usesUnits == true {
                Button {
                    showUnitsPicker = IdentifiableUUID(zoneWithPrep.wrappedValue.id)
                } label: {
                    HStack {
                        Text("Кількість одиниць: \(zoneWithPrep.wrappedValue.unitsCount)")
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundColor(.gray)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
                }
            }
        }
    }
    
    private var totalPriceSection: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
            Text("Загальна вартість:")
                .font(.headline)
                .foregroundColor(.primary)
            Spacer()
            Text("\(Int(item.totalPrice)) грн")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.green)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.green.opacity(0.1))
        .cornerRadius(8)
    }
}

// MARK: - EditAppointmentView
struct EditAppointmentView: View {
    let appointment: Appointment
    @Binding var appointments: [Appointment]
    let clients: [String]
    @Environment(\.dismiss) private var dismiss
    
    // Состояние формы - инициализируется данными из appointment
    @State private var selectedClient: String
    @State private var selectedDate: Date
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var amount: Double
    @State private var prepayment: Double
    @State private var selectedAddress: String
    @State private var comment: String
    @State private var sendNotification: Bool
    @State private var selectedProcedures: [NewAppointmentProcedure]
    
    // UI состояние
    @State private var showUnitsPicker: IdentifiableUUID?
    @EnvironmentObject var adminViewModel: AdminViewModel
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var appointmentsViewModel: AppointmentsViewModel
    
    init(appointment: Appointment, appointments: Binding<[Appointment]>, clients: [String]) {
        self.appointment = appointment
        self._appointments = appointments
        self.clients = clients
        
        // Инициализация состояния формы данными из appointment
        self._selectedClient = State(initialValue: appointment.clientName)
        self._selectedDate = State(initialValue: appointment.date)
        self._startTime = State(initialValue: appointment.startTime)
        self._endTime = State(initialValue: appointment.endTime)
        self._amount = State(initialValue: appointment.amount)
        self._prepayment = State(initialValue: appointment.prepayment)
        self._selectedAddress = State(initialValue: appointment.address)
        self._comment = State(initialValue: appointment.comment)
        self._sendNotification = State(initialValue: appointment.sendNotification)
        self._selectedProcedures = State(initialValue: appointment.procedures)
    }
    
    var body: some View {
        NavigationView {
            Form {
                // Секция клиента
                Section("Клієнт") {
                    Picker("Клієнт", selection: $selectedClient) {
                        ForEach(clients, id: \.self) { client in
                            Text(client).tag(client)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                }
                
                // Секция даты и времени
                Section("Дата та час") {
                    DatePicker("Дата", selection: $selectedDate, displayedComponents: .date)
                    DatePicker("Початок", selection: $startTime, displayedComponents: .hourAndMinute)
                    DatePicker("Кінець", selection: $endTime, displayedComponents: .hourAndMinute)
                }
                
                // Секция процедур
                Section("Процедури") {
                    ForEach($selectedProcedures, id: \.id) { $item in
                        NewProcedureBlockView(
                            item: $item,
                            adminViewModel: adminViewModel,
                            showUnitsPicker: $showUnitsPicker
                        )
                    }
                    .onDelete { indexSet in
                        if selectedProcedures.count > 1 && !indexSet.isEmpty {
                            // Проверяем что все индексы корректны
                            let validIndices = indexSet.filter { $0 < selectedProcedures.count }
                            if !validIndices.isEmpty {
                                selectedProcedures.remove(atOffsets: IndexSet(validIndices))
                            }
                        }
                    }
                    Button(action: { addEmptyProcedure() }) {
                        Label("Додати процедуру", systemImage: "plus")
                    }
                }
                
                // Секция суммы
                Section("Сума") {
                    HStack {
                        Text("Вартість:")
                        Spacer()
                        Text("\(Int(calculatedAmount)) грн")
                            .foregroundColor(.blue)
                            .fontWeight(.medium)
                    }
                    HStack {
                        Text("Передоплата:")
                        Spacer()
                        TextField("0", value: $prepayment, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                        Text("грн")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("До доплати:")
                        Spacer()
                        Text("\(Int(calculatedAmount - prepayment)) грн")
                            .foregroundColor(calculatedAmount - prepayment > 0 ? .orange : .green)
                            .fontWeight(.medium)
                    }
                }
                
                // Секция адреса
                Section("Адреса") {
                    TextField("Введіть адресу", text: $selectedAddress)
                }
                
                // Секция комментария
                Section("Коментар") {
                    TextField("Введіть коментар", text: $comment, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                // Секция уведомлений
                Section("Сповіщення") {
                    Toggle("Надіслати сповіщення", isOn: $sendNotification)
                }
            }
            .navigationTitle("Редагувати запис")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") {
                        updateAppointment()
                    }
                    .disabled(!isFormValid)
                }
            }
        }
    }
    
    // Вычисляемое свойство для автоматического расчета стоимости
    private var calculatedAmount: Double {
        var total = 0.0
        
        for procedureItem in selectedProcedures {
            if procedureItem.isComplete {
                total += procedureItem.totalPrice
            }
        }
        
        return total
    }
    
    private var isFormValid: Bool {
        !selectedClient.isEmpty &&
        !selectedProcedures.isEmpty &&
        selectedProcedures.allSatisfy({ $0.isComplete }) &&
        !selectedAddress.isEmpty &&
        calculatedAmount > 0 &&
        endTime > startTime
    }
    
    private func updateAppointment() {
        if let index = appointments.firstIndex(where: { $0.id == appointment.id }) {
            appointments[index] = Appointment(
                id: appointment.id, // Сохраняем тот же ID
                clientName: selectedClient,
                date: selectedDate,
                startTime: combineDateAndTime(date: selectedDate, time: startTime),
                endTime: combineDateAndTime(date: selectedDate, time: endTime),
                amount: calculatedAmount,
                prepayment: prepayment,
                address: selectedAddress,
                comment: comment,
                sendNotification: sendNotification,
                procedures: selectedProcedures
            )
            
            // Обновляем визит в истории клиента
            updateClientVisit()
            
            // Сохраняем изменения
            appointmentsViewModel.saveAppointments()
            clientsViewModel.saveClients()
        }
        dismiss()
    }
    
    private func updateClientVisit() {
        // Находим клиента по имени - безопасно через guard
        guard let clientIndex = clientsViewModel.clients.firstIndex(where: { "\($0.firstName) \($0.lastName)" == selectedClient }),
              clientIndex < clientsViewModel.clients.count else { 
            print("⚠️ Client not found or index out of range: \(selectedClient)")
            return 
        }
        
        // Безопасно работаем с клиентом
        var client = clientsViewModel.clients[clientIndex]
        
        // Находим соответствующий визит по дате записи (используем исходную дату записи)
        if let visitIndex = client.visits.firstIndex(where: { 
            Calendar.current.isDate($0.date, inSameDayAs: appointment.startTime) 
        }), visitIndex < client.visits.count {
            // Обновляем существующий визит
            let procedureDetails = formatProcedureDetailsForEdit()
            client.visits[visitIndex] = Visit(
                id: client.visits[visitIndex].id, // Сохраняем ID
                date: combineDateAndTime(date: selectedDate, time: startTime),
                procedure: procedureDetails
            )
        } else {
            // Если визит не найден, создаем новый (возможно изменилась дата)
            let procedureDetails = formatProcedureDetailsForEdit()
            let newVisit = Visit(
                id: UUID(),
                date: combineDateAndTime(date: selectedDate, time: startTime),
                procedure: procedureDetails
            )
            client.visits.append(newVisit)
            
            // Автоматическое списание препаратов со склада для нового визита
            autoConsumeStockForProcedures(clientId: client.id, visitId: newVisit.id)
        }
        
        // Безопасно обновляем клиента в массиве
        if clientIndex < clientsViewModel.clients.count {
            clientsViewModel.clients[clientIndex] = client
        }
    }
    
    private func formatProcedureDetailsForEdit() -> String {
        var details: [String] = []
        
        for procedureItem in selectedProcedures {
            guard procedureItem.isComplete else { continue }
            let category = procedureItem.categoryName
            for zoneWithPrep in procedureItem.selectedZones where zoneWithPrep.isComplete {
                var info = "\(category) - \(zoneWithPrep.zoneName)"
                info += " [Препарат: \(zoneWithPrep.preparationName)]"
                if procedureItem.selectedCategory?.usesUnits == true && zoneWithPrep.unitsCount > 1 {
                    info += " ×\(zoneWithPrep.unitsCount)"
                }
                details.append(info)
            }
        }
        return details.isEmpty ? "Процедура" : details.joined(separator: "; ")
    }
    
    private func addEmptyProcedure() {
        selectedProcedures.append(NewAppointmentProcedure())
    }
    
    private func combineDateAndTime(date: Date, time: Date) -> Date {
        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents([.year, .month, .day], from: date)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: time)
        
        var combined = DateComponents()
        combined.year = dateComponents.year
        combined.month = dateComponents.month
        combined.day = dateComponents.day
        combined.hour = timeComponents.hour
        combined.minute = timeComponents.minute
        
        return calendar.date(from: combined) ?? date
    }
    
    // Автоматическое списание препаратов со склада
    private func autoConsumeStockForProcedures(clientId: UUID, visitId: UUID) {
        for procedureItem in selectedProcedures {
            guard procedureItem.isComplete else { continue }
            
            for zoneWithPrep in procedureItem.selectedZones where zoneWithPrep.isComplete {
                guard let preparation = zoneWithPrep.selectedPreparation else { continue }
                
                // Определяем количество единиц для списания
                let unitsToConsume = procedureItem.selectedCategory?.usesUnits == true ? zoneWithPrep.unitsCount : 1
                
                // Автоматически списываем препарат со склада
                adminViewModel.autoConsumeForProcedure(
                    preparation: preparation,
                    unitsUsed: unitsToConsume,
                    clientId: clientId,
                    visitId: visitId
                )
            }
        }
    }
}

#Preview {
    @Previewable @State var appointments: [Appointment] = []
    return AddAppointmentView(appointments: $appointments, clients: [])
        .environmentObject(AdminViewModel())
        .environmentObject(ClientsViewModel())
        .environmentObject(AppointmentsViewModel())
} 