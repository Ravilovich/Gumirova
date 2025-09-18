import SwiftUI
import Combine

// Перечисление для режимов просмотра
enum ViewMode: String, CaseIterable {
    case day = "День"
    case week = "Тиждень"
    case month = "Місяць"
}

@MainActor
class AppointmentsViewModel: ObservableObject {
    @Published var appointments: [Appointment] = []
    @Published var searchText: String = ""
    @Published var selectedDate: Date = Date()
    @Published var showingAddAppointment: Bool = false
    @Published var loadingState: LoadingState = .idle
    @Published var isRefreshing = false
    
    // Новые свойства для UI
    @Published var selectedViewMode: ViewMode = .day
    @Published var editingAppointment: Appointment?
    
    // Локальные состояния для работы без синхронизации
    @Published var isOnline: Bool = true
    @Published var pendingChanges: Int = 0
    
    private let dataService = DataService.shared
    private var cancellables = Set<AnyCancellable>()

    init() {
        self.loadingState = .idle
        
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
        print("📅 AppointmentsViewModel получил уведомление о восстановлении данных")
        
        // Небольшая задержка для стабильности
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.loadAllData()
        }
    }
    
    private func loadAllData() {
        loadAppointmentsData()
    }
    
    // MARK: - Data Loading
    
    func loadAppointmentsData() {
        loadingState = .loading
        
        // Имитируем загрузку данных
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.appointments = self.dataService.loadAppointments()
            self.loadingState = .success
            print("📅 Загружено \(self.appointments.count) записей")
        }
    }
    
    func refreshData() {
        guard !isRefreshing else { return }
        
        isRefreshing = true
        
        // Имитируем обновление данных
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.appointments = self.dataService.loadAppointments()
            self.isRefreshing = false
            print("🔄 Данные записей обновлены")
        }
    }
    
    // MARK: - Appointment Management
    
    func addAppointment(_ appointment: Appointment) {
        appointments.append(appointment)
        saveAppointments()
        print("➕ Добавлена запись: \(appointment.id)")
    }
    
    func updateAppointment(_ appointment: Appointment) {
        if let index = appointments.firstIndex(where: { $0.id == appointment.id }) {
            appointments[index] = appointment
            saveAppointments()
            print("✏️ Обновлена запись: \(appointment.id)")
        }
    }
    
    func deleteAppointment(_ appointment: Appointment) {
        appointments.removeAll { $0.id == appointment.id }
        saveAppointments()
        print("🗑️ Удалена запись: \(appointment.id)")
    }
    
    func updateAppointmentStatus(_ appointmentId: UUID, status: AppointmentStatus) {
        // Для совместимости - новая модель не имеет изменяемый статус
        print("📝 Обновлен статус записи: \(status)")
    }
    
    private func saveAppointments() {
        dataService.saveAppointments(appointments)
    }
    
    // MARK: - Search and Filter
    
    var filteredAppointments: [Appointment] {
        var filtered = appointments
        
        // Фильтрация по дате
        let calendar = Calendar.current
        filtered = filtered.filter { appointment in
            calendar.isDate(appointment.startTime, inSameDayAs: selectedDate)
        }
        
        // Фильтрация по поиску
        if !searchText.isEmpty {
            filtered = filtered.filter { appointment in
                appointment.clientName.localizedCaseInsensitiveContains(searchText) ||
                appointment.serviceName.localizedCaseInsensitiveContains(searchText) ||
                appointment.comment.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return filtered.sorted(by: { $0.startTime < $1.startTime })
    }
    
    func getAppointments(for date: Date) -> [Appointment] {
        let calendar = Calendar.current
        return appointments.filter { appointment in
            calendar.isDate(appointment.startTime, inSameDayAs: date)
        }.sorted(by: { $0.startTime < $1.startTime })
    }
    
    func getAppointments(for client: Client) -> [Appointment] {
        return appointments.filter { $0.clientName == client.fullName }
            .sorted(by: { $0.startTime > $1.startTime })
    }
    
    func getUpcomingAppointments(limit: Int = 10) -> [Appointment] {
        let now = Date()
        return appointments.filter { $0.startTime > now }
            .sorted(by: { $0.startTime < $1.startTime })
            .prefix(limit)
            .map { $0 }
    }
    
    func getTodayAppointments() -> [Appointment] {
        return getAppointments(for: Date())
    }
    
    func getAppointmentsByStatus(_ status: AppointmentStatus) -> [Appointment] {
        // Для совместимости - возвращаем все записи
        return appointments
    }
    
    // MARK: - Statistics
    
    var totalAppointments: Int {
        appointments.count
    }
    
    var todayAppointments: Int {
        getTodayAppointments().count
    }
    
    var upcomingAppointments: Int {
        getUpcomingAppointments().count
    }
    
    var completedAppointments: Int {
        // Для совместимости - подсчитываем завершенные как прошедшие
        let now = Date()
        return appointments.filter { $0.endTime < now }.count
    }
    
    var cancelledAppointments: Int {
        // Для совместимости
        return 0
    }
    
    func getAppointmentStatistics() -> AppointmentStatistics {
        return AppointmentStatistics(
            total: totalAppointments,
            today: todayAppointments,
            upcoming: upcomingAppointments,
            completed: completedAppointments,
            cancelled: cancelledAppointments
        )
    }
    
    // MARK: - Calendar Operations
    
    func getAppointmentsByWeek(for date: Date) -> [Date: [Appointment]] {
        let calendar = Calendar.current
        guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: date) else {
            return [:]
        }
        
        var result: [Date: [Appointment]] = [:]
        var currentDate = weekInterval.start
        
        while currentDate < weekInterval.end {
            let dayAppointments = getAppointments(for: currentDate)
            if !dayAppointments.isEmpty {
                result[currentDate] = dayAppointments
            }
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
        }
        
        return result
    }
    
    func getAppointmentsByMonth(for date: Date) -> [Date: [Appointment]] {
        let calendar = Calendar.current
        guard let monthInterval = calendar.dateInterval(of: .month, for: date) else {
            return [:]
        }
        
        var result: [Date: [Appointment]] = [:]
        var currentDate = monthInterval.start
        
        while currentDate < monthInterval.end {
            let dayAppointments = getAppointments(for: currentDate)
            if !dayAppointments.isEmpty {
                result[currentDate] = dayAppointments
            }
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
        }
        
        return result
    }
    
    func hasAppointments(on date: Date) -> Bool {
        return !getAppointments(for: date).isEmpty
    }
    
    // MARK: - Time Slot Management
    
    func getAvailableTimeSlots(for date: Date, duration: TimeInterval = 3600) -> [TimeSlot] {
        // Просто возвращаем только свободные слоты из основного метода
        return generateDaySlots(for: date).filter { $0.isFree }
    }
    
    func isTimeSlotAvailable(at date: Date, duration: TimeInterval = 3600) -> Bool {
        let calendar = Calendar.current
        
        return !appointments.contains { appointment in
            calendar.isDate(appointment.startTime, inSameDayAs: date) &&
            abs(appointment.startTime.timeIntervalSince(date)) < duration
        }
    }
    
    // MARK: - Validation
    
    func validateAppointment(_ appointment: Appointment) -> ValidationResult {
        var errors: [String] = []
        
        if appointment.clientName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errors.append("Имя клиента не может быть пустым")
        }
        
        if appointment.serviceName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errors.append("Название услуги не может быть пустым")
        }
        
        if appointment.startTime < Date() {
            errors.append("Дата и время не могут быть в прошлом")
        }
        
        if appointment.duration <= 0 {
            errors.append("Продолжительность должна быть больше 0")
        }
        
        if appointment.amount < 0 {
            errors.append("Цена не может быть отрицательной")
        }
        
        // Проверка на пересечение с другими записями
        let hasConflict = appointments.contains { existingAppointment in
            existingAppointment.id != appointment.id &&
            abs(existingAppointment.startTime.timeIntervalSince(appointment.startTime)) < appointment.duration
        }
        
        if hasConflict {
            errors.append("Время пересекается с другой записью")
        }
        
        return ValidationResult(isValid: errors.isEmpty, errors: errors)
    }
    
    // MARK: - Notifications
    
    func scheduleAppointmentReminder(for appointment: Appointment) {
        Task {
            await NotificationService.shared.scheduleAppointmentReminder(
                clientName: appointment.clientName,
                procedureName: appointment.serviceName,
                appointmentDate: appointment.startTime,
                reminderMinutes: 60
            )
        }
    }
    
    func cancelAppointmentReminder(for appointment: Appointment) {
        Task {
            await NotificationService.shared.cancelNotification(with: appointment.id.uuidString)
        }
    }
    
    // MARK: - Backup and Restore
    
    func exportAppointments() -> Data? {
        do {
            let jsonData = try JSONEncoder().encode(appointments)
            return jsonData
        } catch {
            print("❌ Ошибка экспорта записей: \(error)")
            return nil
        }
    }
    
    func importAppointments(from data: Data) -> Bool {
        do {
            let importedAppointments = try JSONDecoder().decode([Appointment].self, from: data)
            appointments = importedAppointments
            saveAppointments()
            print("✅ Импортировано \(importedAppointments.count) записей")
            return true
        } catch {
            print("❌ Ошибка импорта записей: \(error)")
            return false
        }
    }
    
    // MARK: - Data Cleanup
    
    func clearAllData() {
        appointments.removeAll()
        saveAppointments()
        print("🗑️ Все данные записей очищены")
    }
    
    func removeOldAppointments(olderThan date: Date) {
        let initialCount = appointments.count
        appointments.removeAll { $0.startTime < date }
        
        let removedCount = initialCount - appointments.count
        if removedCount > 0 {
            saveAppointments()
            print("🗑️ Удалено \(removedCount) старых записей")
        }
    }
    
    func removeCompletedAppointments() {
        let initialCount = appointments.count
        let now = Date()
        appointments.removeAll { $0.endTime < now }
        
        let removedCount = initialCount - appointments.count
        if removedCount > 0 {
            saveAppointments()
            print("🗑️ Удалено \(removedCount) завершенных записей")
        }
    }
}

// MARK: - Supporting Types

enum AppointmentStatus: String, CaseIterable, Codable {
    case scheduled = "scheduled"
    case confirmed = "confirmed"
    case inProgress = "in_progress"
    case completed = "completed"
    case cancelled = "cancelled"
    case noShow = "no_show"
    
    var localizedString: String {
        switch self {
        case .scheduled: return "Запланировано"
        case .confirmed: return "Подтверждено"
        case .inProgress: return "В процессе"
        case .completed: return "Завершено"
        case .cancelled: return "Отменено"
        case .noShow: return "Не явился"
        }
    }
}

struct AppointmentStatistics {
    let total: Int
    let today: Int
    let upcoming: Int
    let completed: Int
    let cancelled: Int
}

// MARK: - Extensions

extension AppointmentsViewModel {
    func getNextAppointment() -> Appointment? {
        return getUpcomingAppointments(limit: 1).first
    }
    
    func getAppointmentsByDateRange(from startDate: Date, to endDate: Date) -> [Appointment] {
        return appointments.filter { appointment in
            appointment.startTime >= startDate && appointment.startTime <= endDate
        }.sorted(by: { $0.startTime < $1.startTime })
    }
    
    func getAppointmentsByService(_ serviceName: String) -> [Appointment] {
        return appointments.filter { $0.serviceName == serviceName }
            .sorted(by: { $0.startTime > $1.startTime })
    }
    
    func getTotalRevenue() -> Double {
        let now = Date()
        return appointments.filter { $0.endTime < now }
            .reduce(0) { $0 + $1.amount }
    }
    
    func getRevenueByDateRange(from startDate: Date, to endDate: Date) -> Double {
        let now = Date()
        return appointments.filter { appointment in
            appointment.endTime < now &&
            appointment.startTime >= startDate &&
            appointment.startTime <= endDate
        }.reduce(0) { $0 + $1.amount }
    }
    
    func getPopularServices() -> [String: Int] {
        var serviceCount: [String: Int] = [:]
        
        for appointment in appointments {
            serviceCount[appointment.serviceName, default: 0] += 1
        }
        
        return serviceCount
    }
    
    func getAverageAppointmentDuration() -> TimeInterval {
        guard !appointments.isEmpty else { return 0 }
        
        let totalDuration = appointments.reduce(0) { $0 + $1.duration }
        return totalDuration / Double(appointments.count)
    }
    
    func getAppointmentsByMonth(month: Int, year: Int) -> [Appointment] {
        let calendar = Calendar.current
        
        return appointments.filter { appointment in
            let appointmentMonth = calendar.component(.month, from: appointment.startTime)
            let appointmentYear = calendar.component(.year, from: appointment.startTime)
            return appointmentMonth == month && appointmentYear == year
        }
    }
    
    func getRecentAppointments(limit: Int = 10) -> [Appointment] {
        return appointments.sorted(by: { $0.startTime > $1.startTime })
            .prefix(limit)
            .map { $0 }
    }
    
    // MARK: - UI Helper Methods
    
    func loadAppointmentsIfNeeded() {
        if appointments.isEmpty {
            loadAppointmentsData()
        }
    }
    
    func editAppointment(_ appointment: Appointment) {
        editingAppointment = appointment
    }
    
    func deleteAppointment(_ appointment: Appointment) async {
        appointments.removeAll { $0.id == appointment.id }
        saveAppointments()
        print("🗑️ Удалена запись: \(appointment.id)")
    }
    
    var dateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMMM yyyy"
        formatter.locale = Locale(identifier: "uk_UA")
        return formatter.string(from: selectedDate)
    }
    
    func moveDate(by days: Int) {
        selectedDate = Calendar.current.date(byAdding: .day, value: days, to: selectedDate) ?? selectedDate
    }
    
    func generateDaySlots(for date: Date) -> [TimeSlot] {
        let calendar = Calendar.current
        
        // Рабочее время: 07:00 - 22:00
        guard let dayStart = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: date),
              let dayEnd = calendar.date(bySettingHour: 22, minute: 0, second: 0, of: date) else {
            return []
        }
        
        // Получаем все записи на этот день, отсортированные по времени начала
        let dayAppointments = appointments
            .filter { calendar.isDate($0.startTime, inSameDayAs: date) }
            .sorted { $0.startTime < $1.startTime }
        
        // Если нет записей вообще - весь день свободен
        if dayAppointments.isEmpty {
            let fullDayFreeSlot = TimeSlot(
                id: UUID(),
                startTime: dayStart,
                endTime: dayEnd,
                isFree: true,
                appointment: nil
            )
            return [fullDayFreeSlot]
        }
        
        var slots: [TimeSlot] = []
        var currentTime = dayStart
        
        // Проходим по всем записям и создаем слоты
        for appointment in dayAppointments {
            // Если есть свободное время перед записью
            if currentTime < appointment.startTime {
                let freeSlot = TimeSlot(
                    id: UUID(),
                    startTime: currentTime,
                    endTime: appointment.startTime,
                    isFree: true,
                    appointment: nil
                )
                slots.append(freeSlot)
            }
            
            // Добавляем слот с записью
            let appointmentSlot = TimeSlot(
                id: UUID(),
                startTime: appointment.startTime,
                endTime: appointment.endTime,
                isFree: false,
                appointment: appointment
            )
            slots.append(appointmentSlot)
            
            // Обновляем текущее время
            currentTime = appointment.endTime
        }
        
        // Если есть свободное время после последней записи до конца рабочего дня
        if currentTime < dayEnd {
            let freeSlot = TimeSlot(
                id: UUID(),
                startTime: currentTime,
                endTime: dayEnd,
                isFree: true,
                appointment: nil
            )
            slots.append(freeSlot)
        }
        
        return slots
    }
}

// MARK: - TimeSlot Model
struct TimeSlot: Identifiable {
    let id: UUID
    let startTime: Date
    let endTime: Date
    let isFree: Bool
    let appointment: Appointment?
} 