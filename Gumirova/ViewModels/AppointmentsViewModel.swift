import SwiftUI

class AppointmentsViewModel: ObservableObject {
    @Published var selectedViewMode: ViewMode = .day
    @Published var showingAddAppointment: Bool = false
    @Published var selectedDate: Date = Date()
    @Published var appointments: [Appointment] = []

    init() {
        // Не загружаем данные в init - это может вызвать deadlock
        // Загрузка будет происходить при первом onAppear в View
        
        // Подписываемся на уведомления об очистке данных
        NotificationCenter.default.addObserver(
            forName: .dataCleared,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleDataCleared()
        }
    }
    
    func loadAppointmentsIfNeeded() {
        // Загружаем данные только если они еще не загружены
        guard appointments.isEmpty else { return }
        loadAppointments()
    }
    
    private func loadAppointments() {
        self.appointments = DataService.shared.loadAppointments()
        // Больше никаких демо-данных - загружаем только реальные данные
    }
    

    
    func saveAppointments() {
        DataService.shared.saveAppointments(appointments)
    }

    var appointmentsForSelectedDate: [Appointment] {
        appointments.filter { appointment in
            Calendar.current.isDate(appointment.date, inSameDayAs: selectedDate)
        }
    }

    func moveDate(by days: Int) {
        selectedDate = Calendar.current.date(byAdding: .day, value: days, to: selectedDate) ?? selectedDate
    }
    
    func deleteAppointment(_ appointment: Appointment) {
        if let index = appointments.firstIndex(where: { $0.id == appointment.id }) {
            appointments.remove(at: index)
            saveAppointments() // Сохраняем только при изменении
        }
    }
    
    @Published var editingAppointment: Appointment? = nil
    
    func editAppointment(_ appointment: Appointment) {
        editingAppointment = appointment
    }

    var dateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMMM yyyy"
        formatter.locale = Locale(identifier: "uk_UA")
        return formatter.string(from: selectedDate)
    }

    struct TimeSlot: Identifiable {
        let id = UUID()
        let startTime: Date
        let endTime: Date
        let isFree: Bool
        let appointment: Appointment?
    }

    /// Генерирует список слотов (занятые и свободные) для выбранного дня
    func generateDaySlots(for date: Date) -> [TimeSlot] {
        let calendar = Calendar.current
        let workStart = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: date)!
        let workEnd = calendar.date(bySettingHour: 22, minute: 0, second: 0, of: date)!
        let dayApps = appointments.filter { calendar.isDate($0.date, inSameDayAs: date) }.sorted { $0.startTime < $1.startTime }
        var slots: [TimeSlot] = []
        var lastEnd = workStart
        for app in dayApps {
            if app.startTime > lastEnd {
                slots.append(TimeSlot(startTime: lastEnd, endTime: app.startTime, isFree: true, appointment: nil))
            }
            slots.append(TimeSlot(startTime: app.startTime, endTime: app.endTime, isFree: false, appointment: app))
            lastEnd = app.endTime
        }
        if lastEnd < workEnd {
            slots.append(TimeSlot(startTime: lastEnd, endTime: workEnd, isFree: true, appointment: nil))
        }
        // Если нет ни одной записи — весь день свободен
        if dayApps.isEmpty {
            slots = [TimeSlot(startTime: workStart, endTime: workEnd, isFree: true, appointment: nil)]
        }
        return slots
    }
    
    private func handleDataCleared() {
        print("🧹 AppointmentsViewModel: Получено уведомление об очистке данных")
        // Очищаем локальные данные
        appointments = []
        print("✅ AppointmentsViewModel: Данные записей очищены из памяти")
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
} 