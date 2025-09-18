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
    
    @State private var clientName: String = ""
    @State private var serviceName: String = ""
    @State private var selectedDate = Date()
    @State private var duration: TimeInterval = 3600 // 1 час
    @State private var price: Double = 0
    @State private var notes: String = ""
    @State private var selectedClientId: UUID?
    
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var isLoading = false
    
    // Локальные предупреждения вместо AnalyticsValidationService
    @State private var analyticsWarnings: [ValidationWarning] = []
    
    // Параметры для предзаполнения времени
    let preselectedStart: Date?
    let preselectedEnd: Date?
    
    init(appointmentsViewModel: AppointmentsViewModel, 
         clientsViewModel: ClientsViewModel,
         preselectedStart: Date? = nil,
         preselectedEnd: Date? = nil) {
        self.appointmentsViewModel = appointmentsViewModel
        self.clientsViewModel = clientsViewModel
        self.preselectedStart = preselectedStart
        self.preselectedEnd = preselectedEnd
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
                    
                    TextField("Услуга", text: $serviceName)
                    
                    DatePicker("Дата и время", selection: $selectedDate, displayedComponents: [.date, .hourAndMinute])
                    
                    HStack {
                        Text("Продолжительность")
                        Spacer()
                        Picker("Продолжительность", selection: $duration) {
                            Text("30 мин").tag(TimeInterval(1800))
                            Text("1 час").tag(TimeInterval(3600))
                            Text("1.5 часа").tag(TimeInterval(5400))
                            Text("2 часа").tag(TimeInterval(7200))
                        }
                        .pickerStyle(MenuPickerStyle())
                    }
                    
                    HStack {
                        Text("Цена")
                        Spacer()
                        TextField("0", value: $price, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                        Text("₽")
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
            .navigationTitle("Новая запись")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        saveAppointment()
                    }
                    .disabled(isLoading || clientName.isEmpty || serviceName.isEmpty)
                }
            }
            .alert("Ошибка", isPresented: $showingAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
                    }
            }
            .onAppear {
                loadAnalyticsWarnings()
                
                // Предзаполняем время, если был выбран свободный слот
                if let startTime = preselectedStart {
                    selectedDate = startTime
                }
                
                if let startTime = preselectedStart, let endTime = preselectedEnd {
                    duration = endTime.timeIntervalSince(startTime)
                }
            }
    }
    
    private func saveAppointment() {
        isLoading = true
        
        let startTime = selectedDate
        let endTime = selectedDate.addingTimeInterval(duration)
        
        let appointment = Appointment(
            id: UUID(),
            clientName: clientName.trimmingCharacters(in: .whitespacesAndNewlines),
            date: Calendar.current.startOfDay(for: selectedDate),
            startTime: startTime,
            endTime: endTime,
            amount: price,
            prepayment: 0,
            address: "",
            comment: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            sendNotification: true,
            procedures: []
        )
        
        // Валидация
        let validationResult = appointmentsViewModel.validateAppointment(appointment)
        
        if !validationResult.isValid {
            alertMessage = validationResult.errors.joined(separator: "\n")
            showingAlert = true
            isLoading = false
            return
        }
        
        // Сохранение
        appointmentsViewModel.addAppointment(appointment)
        
        // Планирование напоминания
        appointmentsViewModel.scheduleAppointmentReminder(for: appointment)
        
        isLoading = false
        dismiss()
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
} 