//
//  AddAppointmentView.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI

struct AddAppointmentView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var appointmentsViewModel: AppointmentsViewModel
    @ObservedObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    
    @State private var clientName: String = ""
    @State private var serviceName: String = ""
    @State private var selectedDate = Date()
    @State private var duration: TimeInterval = 0
    @State private var price: Double = 0
    @State private var notes: String = ""
    @State private var selectedClientId: UUID?
    @State private var selectedCategoryId: UUID?
    @State private var selectedZoneId: UUID?
    @State private var selectedPreparationId: UUID?
    @State private var selectedProcedure: NewAppointmentProcedure?
    @State private var defaultPrice: Double = 0
    @State private var isManualEntry: Bool = false
    
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var isLoading = false
    
    // Локальные предупреждения вместо AnalyticsValidationService
    @State private var analyticsWarnings: [ValidationWarning] = []
    
    // Параметры для предзаполнения времени
    let preselectedStart: Date?
    let preselectedEnd: Date?
    let editingAppointment: Appointment?
    
    init(appointmentsViewModel: AppointmentsViewModel, 
         clientsViewModel: ClientsViewModel,
         editingAppointment: Appointment? = nil,
         preselectedStart: Date? = nil,
         preselectedEnd: Date? = nil) {
        self.appointmentsViewModel = appointmentsViewModel
        self.clientsViewModel = clientsViewModel
        self.editingAppointment = editingAppointment
        self.preselectedStart = preselectedStart
        self.preselectedEnd = preselectedEnd

        if let appointment = editingAppointment {
            _clientName = State(initialValue: appointment.clientName)
            _serviceName = State(initialValue: appointment.serviceName)
            _selectedDate = State(initialValue: appointment.startTime)
            _duration = State(initialValue: appointment.endTime.timeIntervalSince(appointment.startTime))
            _price = State(initialValue: appointment.amount)
            _notes = State(initialValue: appointment.comment)

            let firstProcedure = appointment.procedures.first
            let isManual = firstProcedure?.selectedZones.isEmpty ?? true
            _isManualEntry = State(initialValue: isManual)

            var initialDefaultPrice = appointment.amount

            if let procedure = firstProcedure, !isManual {
                _selectedProcedure = State(initialValue: procedure)
                if let category = procedure.selectedCategory {
                    _selectedCategoryId = State(initialValue: category.id)
                }
                if let zoneSelection = procedure.selectedZones.first {
                    _selectedZoneId = State(initialValue: zoneSelection.zone.id)
                    if let preparation = zoneSelection.selectedPreparation {
                        _selectedPreparationId = State(initialValue: preparation.id)
                        initialDefaultPrice = preparation.procedurePrice
                    }
                }
            }

            _defaultPrice = State(initialValue: initialDefaultPrice)
        } else {
            _defaultPrice = State(initialValue: 0)
            _isManualEntry = State(initialValue: false)
        }
    }

    private var availableCategories: [ProcedureCategory] {
        adminViewModel.procedureCategories.filter { category in
            guard category.isActive else { return false }
            return !category.zones.filter { $0.usesFixedPrice || !$0.preparations.isEmpty }.isEmpty
        }
    }

    private var hasCatalogServices: Bool {
        !availableCategories.isEmpty
    }

    private var selectedCategory: ProcedureCategory? {
        guard let id = selectedCategoryId else { return nil }
        return availableCategories.first { $0.id == id }
    }

    private var availableZones: [ProcedureZone] {
        selectedCategory?.zones.filter { $0.usesFixedPrice || !$0.preparations.isEmpty } ?? []
    }

    private var selectedZone: ProcedureZone? {
        guard let id = selectedZoneId else { return nil }
        return availableZones.first { $0.id == id }
    }

    private var availablePreparations: [ZonePreparation] {
        selectedZone?.preparations ?? []
    }

    private var selectedPreparation: ZonePreparation? {
        guard let id = selectedPreparationId else { return nil }
        return availablePreparations.first { $0.id == id }
    }

    private var isEditing: Bool {
        editingAppointment != nil
    }

    private var zoneDisplayText: String {
        guard let zone = selectedZone else { return "Выберите зону" }
        if zone.usesFixedPrice && zone.fixedPrice > 0 {
            let priceText = NumberFormatterHelper.shared.formatCurrency(zone.fixedPrice)
            return "\(zone.name) • \(priceText)"
        }
        return zone.name
    }

    private var preparationDisplayText: String {
        guard let zone = selectedZone else { return "Выберите препарат" }
        if zone.usesFixedPrice {
            return NumberFormatterHelper.shared.formatCurrency(zone.fixedPrice)
        }
        guard let preparation = selectedPreparation else {
            return "Выберите препарат"
        }
        let priceText = NumberFormatterHelper.shared.formatCurrency(preparation.procedurePrice)
        return "\(preparation.displayName) • \(priceText)"
    }

    var body: some View {
        NavigationView {
            Form {
                Section("Информация о записи") {
                    // Выбор клиента
                    if clientsViewModel.clients.isEmpty {
                        TextField("Имя клиента", text: $clientName)
                    } else {
                        Picker("Клиент", selection: $selectedClientId) {
                            Text("Выберите клиента").tag(Optional<UUID>.none)
                            ForEach(clientsViewModel.clients) { client in
                                Text(client.name).tag(Optional(client.id))
                            }
                        }
                        .onChange(of: selectedClientId) { _, newValue in
                            if let clientId = newValue,
                               let client = clientsViewModel.clients.first(where: { $0.id == clientId }) {
                                clientName = client.name
                            }
                        }
                    }
                    
                    if !hasCatalogServices || isManualEntry {
                        TextField("Услуга", text: $serviceName)
                    } else {
                        Picker("Услуга", selection: $selectedCategoryId) {
                            Text("Выберите услугу")
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                                .tag(Optional<UUID>.none)
                            ForEach(availableCategories) { category in
                                Text(category.name)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)
                                    .tag(Optional(category.id))
                            }
                        }
                        .pickerStyle(MenuPickerStyle())

                        if !availableZones.isEmpty {
                            Picker(selection: $selectedZoneId) {
                                Text("Выберите зону")
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)
                                    .tag(Optional<UUID>.none)
                                ForEach(availableZones) { zone in
                                    let label = zone.usesFixedPrice && zone.fixedPrice > 0
                                        ? "\(zone.name) • \(NumberFormatterHelper.shared.formatCurrency(zone.fixedPrice))"
                                        : zone.name
                                    Text(label)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.6)
                                        .tag(Optional(zone.id))
                                }
                            } label: {
                                HStack {
                                    Text("Зона")
                                    Spacer()
                                    Text(zoneDisplayText)
                                        .lineLimit(1)
                                        .truncationMode(.tail)
                                        .minimumScaleFactor(0.5)
                                        .foregroundColor(.blue)
                                }
                            }
                            .pickerStyle(.menu)
                        }

                        if let zone = selectedZone, !zone.usesFixedPrice, !availablePreparations.isEmpty {
                            Picker(selection: $selectedPreparationId) {
                                Text("Выберите препарат")
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)
                                    .tag(Optional<UUID>.none)
                                ForEach(availablePreparations) { preparation in
                                    let priceText = NumberFormatterHelper.shared.formatCurrency(preparation.procedurePrice)
                                    Text("\(preparation.displayName) • \(priceText)")
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.6)
                                        .tag(Optional(preparation.id))
                                }
                            } label: {
                                HStack {
                                    Text("Препарат")
                                    Spacer()
                                    Text(preparationDisplayText)
                                        .lineLimit(1)
                                        .truncationMode(.tail)
                                        .minimumScaleFactor(0.5)
                                        .foregroundColor(.blue)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    }
                    
                    DatePicker("Дата и время", selection: $selectedDate, displayedComponents: [.date, .hourAndMinute])
                    
                    DatePicker("Продолжительность", selection: durationPickerBinding, in: durationSelectionRange, displayedComponents: [.hourAndMinute])
                        .datePickerStyle(.compact)
                        .disabled(!isDurationEnabled)
                        .opacity(isDurationEnabled ? 1 : 0.4)
                    
                    HStack {
                        Text("Цена")
                        Spacer()
                        TextField("0", value: $price, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                        Text("грн")
                    }
                }
                
                Section("Заметки") {
                    TextField("Дополнительная информация", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                // Предупреждения аналитики
                if !analyticsWarnings.isEmpty {
                    Section("Системные уведомления") {
                        AnalyticsWarningsView(warnings: analyticsWarnings)
                    }
                }
            }
            .navigationTitle(isEditing ? "Редактирование записи" : "Новая запись")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(isEditing ? "Обновить" : "Сохранить") {
                        saveAppointment()
                    }
                    .disabled(isLoading || clientName.isEmpty || !isServiceSelectionValid)
                }
            }
            .alert("Ошибка", isPresented: $showingAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
                    }
            }
            .onAppear {
                adminViewModel.loadDataIfNeeded()
                loadAnalyticsWarnings()
                
                // Предзаполняем время, если был выбран свободный слот
                if let startTime = preselectedStart {
                    selectedDate = startTime
                }
                
                if let startTime = preselectedStart, let endTime = preselectedEnd {
                    duration = endTime.timeIntervalSince(startTime)
                }
                clampDurationToBounds()
                if !hasCatalogServices {
                    isManualEntry = true
                }
                updateSelectionDerivedValues()
                syncEditingClientIfNeeded()
            }
            .onChange(of: selectedDate) { _, _ in
                duration = 0
                clampDurationToBounds()
            }
            .onChange(of: selectedCategoryId) { _, newValue in
                if newValue == nil {
                    isManualEntry = true
                    selectedZoneId = nil
                    selectedPreparationId = nil
                    selectedProcedure = nil
                    defaultPrice = 0
                } else {
                    isManualEntry = false
                    selectedZoneId = nil
                    selectedPreparationId = nil
                    defaultPrice = 0
                    price = 0
                }
                updateSelectionDerivedValues()
            }
            .onChange(of: selectedZoneId) { _, _ in
                selectedPreparationId = nil
                selectedProcedure = nil
                defaultPrice = 0
                price = 0
                updateSelectionDerivedValues()
            }
            .onChange(of: selectedPreparationId) { _, _ in
                updateSelectionDerivedValues()
            }
            .onChange(of: price) { _, newValue in
                updateProcedurePrice(with: newValue)
            }
            .onChange(of: clientsViewModel.clients.count) { _, _ in
                syncEditingClientIfNeeded()
            }
            .onChange(of: adminViewModel.procedureCategories.count) { _, _ in
                if editingAppointment == nil {
                    isManualEntry = !hasCatalogServices
                }
                updateSelectionDerivedValues()
            }
    }
    
    private func saveAppointment() {
        isLoading = true
        
        let trimmedClientName = clientName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedServiceName = serviceName.trimmingCharacters(in: .whitespacesAndNewlines)
        let startTime = selectedDate
        let endTime = selectedDate.addingTimeInterval(duration)
        
        updateProcedurePrice(with: price)
        
        var appointmentProcedures: [NewAppointmentProcedure] = []
        if let procedure = selectedProcedure {
            appointmentProcedures = [procedure]
        } else if (isManualEntry || !hasCatalogServices) && !trimmedServiceName.isEmpty {
            let customCategory = ProcedureCategory(name: trimmedServiceName, description: "", zones: [])
            appointmentProcedures = [NewAppointmentProcedure(selectedCategory: customCategory, selectedZones: [])]
        }
        
        let appointment = Appointment(
            id: editingAppointment?.id ?? UUID(),
            clientName: trimmedClientName,
            date: Calendar.current.startOfDay(for: selectedDate),
            startTime: startTime,
            endTime: endTime,
            amount: price,
            prepayment: editingAppointment?.prepayment ?? 0,
            address: editingAppointment?.address ?? "",
            comment: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            sendNotification: editingAppointment?.sendNotification ?? true,
            procedures: appointmentProcedures
        )
        
        // Валидация
        let validationResult = appointmentsViewModel.validateAppointment(appointment)
        
        if !validationResult.isValid {
            alertMessage = validationResult.errors.joined(separator: "\n")
            showingAlert = true
            isLoading = false
            return
        }
        
        if isEditing {
            appointmentsViewModel.updateAppointment(appointment)
            appointmentsViewModel.scheduleAppointmentReminder(for: appointment)
        } else {
            appointmentsViewModel.addAppointment(appointment)
            appointmentsViewModel.scheduleAppointmentReminder(for: appointment)
        }
        
        isLoading = false
        dismiss()
    }
    
    private var durationPickerBinding: Binding<Date> {
        Binding(
            get: {
                durationBaseDate.addingTimeInterval(duration)
            },
            set: { newValue in
                let calendar = Calendar.current
                let components = calendar.dateComponents([.hour, .minute], from: newValue)
                guard let hour = components.hour, let minute = components.minute else { return }
                let normalized = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: durationBaseDate) ?? durationBaseDate
                var interval = normalized.timeIntervalSince(durationBaseDate)
                if interval < 0 {
                    interval = 0
                }
                let upperBound = durationSelectionRange.upperBound.timeIntervalSince(durationBaseDate)
                interval = min(interval, upperBound)
                duration = interval
            }
        )
    }
    
    private var durationBaseDate: Date {
        selectedDate
    }
    
    private var durationSelectionRange: ClosedRange<Date> {
        let start = durationBaseDate
        let maxDate = Calendar.current.date(byAdding: .hour, value: 12, to: start) ?? start.addingTimeInterval(12 * 3600)
        return start...maxDate
    }
    
    private var isDurationEnabled: Bool {
        !hasCatalogServices || isManualEntry || selectedZone != nil
    }

    private var isServiceSelectionValid: Bool {
        if hasCatalogServices && !isManualEntry {
            guard let zone = selectedZone else { return false }
            return zone.usesFixedPrice || selectedPreparation != nil
        } else {
            return !serviceName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    private func updateSelectionDerivedValues() {
        if !hasCatalogServices || isManualEntry {
            selectedProcedure = nil
            return
        }

        guard let category = selectedCategory else {
            if selectedCategoryId != nil {
                return
            }
            serviceName = ""
            selectedProcedure = nil
            defaultPrice = 0
            price = 0
            return
        }

        serviceName = category.name

        guard let zone = selectedZone else {
            selectedProcedure = nil
            defaultPrice = 0
            price = 0
            return
        }

        clampDurationToBounds()

        let previousDefault = defaultPrice
        var preparationForProcedure: ZonePreparation? = nil

        if zone.usesFixedPrice {
            defaultPrice = zone.fixedPrice
            if selectedProcedure == nil || abs(price - previousDefault) < 0.01 {
                price = defaultPrice
            }
        } else {
            guard let preparation = selectedPreparation else {
                selectedProcedure = nil
                defaultPrice = 0
                price = 0
                return
            }
            preparationForProcedure = preparation
            defaultPrice = preparation.procedurePrice
            if selectedProcedure == nil || abs(price - previousDefault) < 0.01 {
                price = defaultPrice
            }
        }

        let units = selectedProcedure?.selectedZones.first?.unitsCount ?? 1
        selectedProcedure = makeProcedure(category: category, zone: zone, preparation: preparationForProcedure, units: units)
        updateProcedurePrice(with: price)
    }

    private func clampDurationToBounds() {
        let upperBound = durationSelectionRange.upperBound.timeIntervalSince(durationBaseDate)
        duration = min(max(duration, 0), upperBound)
    }

    private func syncEditingClientIfNeeded() {
        guard let editingAppointment, selectedClientId == nil else { return }
        if let matched = clientsViewModel.clients.first(where: { $0.name == editingAppointment.clientName }) {
            selectedClientId = matched.id
        }
    }

    private func updateProcedurePrice(with newPrice: Double) {
        guard var procedure = selectedProcedure else { return }
        guard !procedure.selectedZones.isEmpty else { return }
        var zones = procedure.selectedZones
        if abs(newPrice - defaultPrice) < 0.01 {
            zones[0].customPrice = nil
        } else {
            zones[0].customPrice = newPrice
        }
        procedure.selectedZones = zones
        selectedProcedure = procedure
    }

    private func makeProcedure(category: ProcedureCategory, zone: ProcedureZone, preparation: ZonePreparation?, units: Int) -> NewAppointmentProcedure {
        var zoneSelection = SelectedZoneWithPrep(zone: zone, selectedPreparation: preparation, unitsCount: category.usesUnits ? max(units, 1) : 1)
        zoneSelection.customPrice = nil
        return NewAppointmentProcedure(selectedCategory: category, selectedZones: [zoneSelection])
    }

    private func loadAnalyticsWarnings() {
        // Генерируем локальные предупреждения
        analyticsWarnings = [
            ValidationWarning(
                title: "Рекомендация по времени",
                message: "Лучшее время для записей: 10:00-18:00",
                severity: .info
            )
        ]
        
        // Проверяем время записи
        let hour = Calendar.current.component(.hour, from: selectedDate)
        if hour < 9 || hour > 18 {
            analyticsWarnings.append(
                ValidationWarning(
                    title: "Нестандартное время",
                    message: "Запись назначена на нерабочее время",
                    severity: .warning
                )
            )
        }
    }
}

#Preview {
    AddAppointmentView(
        appointmentsViewModel: AppointmentsViewModel(),
        clientsViewModel: ClientsViewModel()
    )
    .environmentObject(AdminViewModel())
} 
