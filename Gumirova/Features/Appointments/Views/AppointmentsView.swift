//
//  AppointmentsView.swift
//  Gumirova
//
//  Created by Ренат Гумиров on 24.06.2025.
//

import SwiftUI

// AppointmentProcedure перенесена в Models/DataModels.swift

// Appointment модель перенесена в Models/DataModels.swift

struct SlotToBook: Identifiable, Equatable {
    let id = UUID()
    let start: Date
    let end: Date
}

struct AppointmentsView: View {
    @StateObject private var viewModel = AppointmentsViewModel()
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @EnvironmentObject var adminViewModel: AdminViewModel
    @State private var slotToBook: SlotToBook? = nil
    @State private var appointmentToConduct: Appointment? = nil
    
    var body: some View {
        NavigationView {
            ZStack {
                VStack(spacing: 0) {
                    // Сегментированный контрол для выбора режима просмотра
                    Picker("Режим перегляду", selection: $viewModel.selectedViewMode) {
                        ForEach(ViewMode.allCases, id: \ .self) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: AppTheme.CornerRadius.md)
                            .fill(AppTheme.Colors.secondaryBackground)
                    )
                    
                    switch viewModel.selectedViewMode {
                    case .day:
                        VStack(spacing: 0) {
                            // Заголовок с датой и стрелками
                        HStack {
                                Button(action: { viewModel.moveDate(by: -1) }) {
                                    Image(systemName: "chevron.left")
                                        .font(.title2)
                                }
                                Spacer()
                                Text(viewModel.dateString)
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                Spacer()
                                Button(action: { viewModel.moveDate(by: 1) }) {
                                    Image(systemName: "chevron.right")
                                        .font(.title2)
                                }
                            }
                        .padding()
                        .background(AppTheme.Colors.secondaryBackground)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.md))
                            DaySlotsView(
                                slots: viewModel.generateDaySlots(for: viewModel.selectedDate),
                                onFreeSlotTap: { slotToBook = SlotToBook(start: $0.startTime, end: $0.endTime) },
                                onDeleteAppointment: { appointment in
                                    Task { await deleteAppointmentAndVisit(appointment) }
                                },
                                onEditAppointment: { viewModel.editAppointment($0) },
                                onConductProcedure: { appointment in
                                    appointmentToConduct = appointment
                                }
                            )
                        }
                    case .week:
                        VStack(spacing: 0) {
                            WeekView(appointments: viewModel.appointments, selectedDate: $viewModel.selectedDate)
                            DaySlotsView(
                                slots: viewModel.generateDaySlots(for: viewModel.selectedDate),
                                onFreeSlotTap: { slotToBook = SlotToBook(start: $0.startTime, end: $0.endTime) },
                                onDeleteAppointment: { appointment in
                                    Task { await deleteAppointmentAndVisit(appointment) }
                                },
                                onEditAppointment: { viewModel.editAppointment($0) },
                                onConductProcedure: { appointment in
                                    appointmentToConduct = appointment
                                }
                            )
                        }
                    case .month:
                        VStack(spacing: 0) {
                            MonthView(appointments: viewModel.appointments, selectedDate: $viewModel.selectedDate)
                            DaySlotsView(
                                slots: viewModel.generateDaySlots(for: viewModel.selectedDate),
                                onFreeSlotTap: { slotToBook = SlotToBook(start: $0.startTime, end: $0.endTime) },
                                onDeleteAppointment: { appointment in
                                    Task { await deleteAppointmentAndVisit(appointment) }
                                },
                                onEditAppointment: { viewModel.editAppointment($0) },
                                onConductProcedure: { appointment in
                                    appointmentToConduct = appointment
                                }
                            )
                        }
                    }
                }
                // FAB — плавающая кнопка
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button(action: { viewModel.showingAddAppointment = true }) {
                            ZStack {
                                Circle()
                                    .fill(AppTheme.Colors.primaryGradient)
                                    .frame(width: 56, height: 56)
                                    .shadow(color: AppTheme.Colors.primary.opacity(0.25), radius: 8, x: 0, y: 4)
                                Image(systemName: "plus")
                                    .font(.system(size: 28, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                        .padding(.trailing, 24)
                        .padding(.bottom, 32)
                        .accessibilityLabel("Забронювати візит")
                    }
                }
            }
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $viewModel.showingAddAppointment) {
                AddAppointmentView(
                    appointmentsViewModel: viewModel,
                    clientsViewModel: clientsViewModel
                )
                .environmentObject(adminViewModel)
            }
            .sheet(item: $slotToBook, onDismiss: { slotToBook = nil }) { slot in
                AddAppointmentView(
                    appointmentsViewModel: viewModel,
                    clientsViewModel: clientsViewModel,
                    preselectedStart: slot.start,
                    preselectedEnd: slot.end
                )
                .environmentObject(adminViewModel)
            }
            .sheet(item: $viewModel.editingAppointment, onDismiss: { viewModel.editingAppointment = nil }) { appointment in
                AddAppointmentView(
                    appointmentsViewModel: viewModel,
                    clientsViewModel: clientsViewModel,
                    editingAppointment: appointment
                )
                .environmentObject(adminViewModel)
            }
            .sheet(item: $appointmentToConduct, onDismiss: { appointmentToConduct = nil }) { appointment in
                ConductProcedureView(appointment: .constant(appointment))
                    .environmentObject(adminViewModel)
                    .environmentObject(clientsViewModel)
            }
        }
        .onAppear {
            viewModel.loadAppointmentsIfNeeded()
            clientsViewModel.loadClientsIfNeeded() // Загружаем клиентов заранее
        }
    }
    
    private func deleteAppointmentAndVisit(_ appointment: Appointment) async {
        // Удаляем запись
        await viewModel.deleteAppointment(appointment)
        
        // Удаляем соответствующий визит из истории клиента
        guard let clientIndex = clientsViewModel.clients.firstIndex(where: { "\($0.firstName) \($0.lastName)" == appointment.clientName }),
              clientIndex < clientsViewModel.clients.count else { 
            print("⚠️ Client not found for appointment: \(appointment.clientName)")
            return 
        }
        
        // Безопасно удаляем визиты в тот же день
        let calendar = Calendar.current
        if clientIndex < clientsViewModel.clients.count {
            clientsViewModel.clients[clientIndex].visits.removeAll { visit in
                calendar.isDate(visit.date, inSameDayAs: appointment.startTime)
            }
            // Изменения автоматически сохраняются в ClientsViewModel
        }
    }
}

// MARK: - Day View
struct DayView: View {
    let appointments: [Appointment]
    @Binding var selectedDate: Date
    
    var body: some View {
        VStack {
            // Заголовок с датой
            HStack {
                Button(action: { moveDate(by: -1) }) {
                    Image(systemName: "chevron.left")
                        .font(.title2)
                }
                
                Spacer()
                
                Text(dateString)
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button(action: { moveDate(by: 1) }) {
                    Image(systemName: "chevron.right")
                        .font(.title2)
                }
            }
            .padding()
            
            if appointments.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "calendar.badge.plus")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    
                    Text("На цей день немає записів")
                        .font(.title2)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    
                    Text("Додайте запис, натиснувши кнопку 'Забронювати візит'")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(appointments.sorted { $0.startTime < $1.startTime }) { appointment in
                    DayAppointmentRow(appointment: appointment)
                }
                .listStyle(PlainListStyle())
            }
        }
    }
    
    private var dateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMMM yyyy"
        formatter.locale = Locale(identifier: "uk_UA")
        return formatter.string(from: selectedDate)
    }
    
    private func moveDate(by days: Int) {
        selectedDate = Calendar.current.date(byAdding: .day, value: days, to: selectedDate) ?? selectedDate
    }
}

// MARK: - Week View
struct WeekView: View {
    let appointments: [Appointment]
    @Binding var selectedDate: Date
    
    var body: some View {
        VStack {
            // Навигация по неделям
            HStack {
                Button(action: { moveWeek(by: -1) }) {
                    Image(systemName: "chevron.left")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
                Spacer()
                Text(weekRangeString)
                    .font(.title3)
                    .fontWeight(.semibold)
                Spacer()
                Button(action: { moveWeek(by: 1) }) {
                    Image(systemName: "chevron.right")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
            
            // Сетка дней недели
            HStack(spacing: 0) {
                ForEach(weekDays, id: \.self) { day in
                    let isSelected = Calendar.current.isDate(day, inSameDayAs: selectedDate)
                    let _ = Calendar.current.isDateInToday(day)
                    let hasApp = hasAppointments(for: day)
                    VStack(spacing: 4) {
                        Text(shortWeekday(for: day))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        ZStack {
                            if isSelected {
                                Circle()
                                    .fill(Color.blue)
                                    .frame(width: 32, height: 32)
                            }
                            Text(dayNumber(for: day))
                                .font(.body)
                                .fontWeight(isSelected ? .bold : .regular)
                                .foregroundColor(isSelected ? .white : (isCurrentMonth(day) ? .primary : .gray))
                        }
                        if hasApp {
                            Circle()
                                .fill(isSelected ? .white : .blue)
                                .frame(width: 6, height: 6)
                        } else {
                            Spacer().frame(height: 6)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        selectedDate = day
                    }
                }
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 8)
            // Удаляем Spacer() который создавал большой отступ
        }
        // Добавляем свайп-жесты для навигации по неделям
        .gesture(
            DragGesture()
                .onEnded { value in
                    if value.translation.width > 50 {
                        // Свайп вправо - предыдущая неделя
                        moveWeek(by: -1)
                    } else if value.translation.width < -50 {
                        // Свайп влево - следующая неделя
                        moveWeek(by: 1)
                    }
        }
        )
    }
    
    private var weekDays: [Date] {
        let calendar = Calendar.current
        let startOfWeek = calendar.dateInterval(of: .weekOfYear, for: selectedDate)?.start ?? selectedDate
        return (0..<7).compactMap { day in
            calendar.date(byAdding: .day, value: day, to: startOfWeek)
        }
    }
    
    private var weekRangeString: String {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "uk_UA")
        formatter.dateFormat = "d MMMM"
        let startOfWeek = calendar.dateInterval(of: .weekOfYear, for: selectedDate)?.start ?? selectedDate
        let endOfWeek = calendar.date(byAdding: .day, value: 6, to: startOfWeek) ?? selectedDate
        let year = calendar.component(.year, from: endOfWeek)
        return "\(formatter.string(from: startOfWeek)) – \(formatter.string(from: endOfWeek)) \(year)"
    }
    
    private func moveWeek(by weeks: Int) {
        selectedDate = Calendar.current.date(byAdding: .weekOfYear, value: weeks, to: selectedDate) ?? selectedDate
    }
    
    private func hasAppointments(for date: Date) -> Bool {
        appointments.contains { appointment in
            Calendar.current.isDate(appointment.date, inSameDayAs: date)
        }
    }
    
    private func dayNumber(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }
    
    private func shortWeekday(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "uk_UA")
        formatter.dateFormat = "EE"
        return formatter.string(from: date).capitalized
    }
    
    private func isCurrentMonth(_ date: Date) -> Bool {
        Calendar.current.isDate(date, equalTo: selectedDate, toGranularity: .month)
    }
}

// MARK: - Month View
struct MonthView: View {
    let appointments: [Appointment]
    @Binding var selectedDate: Date
    
    var body: some View {
        VStack {
            // Навигация по месяцам
            HStack {
                Button(action: { moveMonth(by: -1) }) {
                    Image(systemName: "chevron.left")
                        .font(.title2)
                }
                
                Spacer()
                
                Text(monthString)
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button(action: { moveMonth(by: 1) }) {
                    Image(systemName: "chevron.right")
                        .font(.title2)
                }
            }
            .padding()
            
            // Календарь
            MonthCalendarView(
                appointments: appointments,
                selectedDate: $selectedDate
            )
            
            Spacer()
        }
        // Добавляем свайп-жесты для навигации по месяцам
        .gesture(
            DragGesture()
                .onEnded { value in
                    if value.translation.width > 50 {
                        // Свайп вправо - предыдущий месяц
                        moveMonth(by: -1)
                    } else if value.translation.width < -50 {
                        // Свайп влево - следующий месяц
                        moveMonth(by: 1)
                    }
                }
        )
    }
    
    private var monthString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        formatter.locale = Locale(identifier: "uk_UA")
        return formatter.string(from: selectedDate).capitalized
    }
    
    private func moveMonth(by months: Int) {
        selectedDate = Calendar.current.date(byAdding: .month, value: months, to: selectedDate) ?? selectedDate
    }
}

// MARK: - Supporting Views
struct DayAppointmentRow: View {
    let appointment: Appointment
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(appointment.clientName)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(appointment.procedures.compactMap { procedure in
                        guard procedure.isComplete else { return nil }
                        return procedure.selectedZones.compactMap { zoneWithPrep in
                            var str = "\(procedure.categoryName) - \(zoneWithPrep.zoneName)"
                            str += " [\(zoneWithPrep.preparationName)]"
                            if procedure.selectedCategory?.usesUnits == true && zoneWithPrep.unitsCount > 1 {
                                str += " ×\(zoneWithPrep.unitsCount)"
                            }
                            return str
                        }.joined(separator: ", ")
                    }.joined(separator: ", "))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(timeRange)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.blue)
                    
                    Text("\(Int(appointment.amount)) грн")
                        .font(.caption)
                        .foregroundColor(.green)
                }
            }
            
            if !appointment.comment.isEmpty {
                Text(appointment.comment)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
            }
            
            Divider()
        }
        .padding(.vertical, 4)
    }
    
    private var timeRange: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let start = formatter.string(from: appointment.startTime)
        let end = formatter.string(from: appointment.endTime)
        return "\(start) - \(end)"
    }
}

struct MonthCalendarView: View {
    let appointments: [Appointment]
    @Binding var selectedDate: Date
    
    var body: some View {
        VStack(spacing: 8) {
            // Дни недели
            HStack {
                ForEach(["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Нд"], id: \.self) { day in
                    Text(day)
                        .font(.caption)
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal)
            
            // Календарная сетка
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 0) {
                ForEach(Array(monthDays.enumerated()), id: \.offset) { index, date in
                    MonthDayCell(
                        date: date,
                        isSelected: Calendar.current.isDate(date, inSameDayAs: selectedDate),
                        hasAppointments: hasAppointments(for: date),
                        isCurrentMonth: Calendar.current.isDate(date, equalTo: selectedDate, toGranularity: .month)
                    )
                    .onTapGesture {
                        selectedDate = date
                    }
                }
            }
            .padding(.horizontal)
        }
    }
    
    private var monthDays: [Date] {
        let calendar = Calendar.current
        let startOfMonth = calendar.dateInterval(of: .month, for: selectedDate)?.start ?? selectedDate
        let range = calendar.range(of: .day, in: .month, for: selectedDate) ?? 1..<31
        _ = range.count
        let firstWeekday = calendar.component(.weekday, from: startOfMonth)
        // Пн = 2, Вс = 1, поэтому offset:
        let offset = (firstWeekday + 5) % 7 // 0 для Пн, 6 для Вс
        
        // Даты предыдущего месяца
        var days: [Date] = []
        if let prevMonth = calendar.date(byAdding: .month, value: -1, to: startOfMonth),
           let prevRange = calendar.range(of: .day, in: .month, for: prevMonth) {
            let prevDays = prevRange.count
            for i in 0..<offset {
                if let date = calendar.date(byAdding: .day, value: prevDays - offset + i, to: prevMonth) {
                    days.append(date)
                }
            }
        }
        // Даты текущего месяца
        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: startOfMonth) {
                days.append(date)
            }
        }
        // Даты следующего месяца
        let total = days.count
        let nextDays = 42 - total // 6 строк по 7 дней
        if let nextMonth = calendar.date(byAdding: .month, value: 1, to: startOfMonth) {
            for i in 0..<nextDays {
                if let date = calendar.date(byAdding: .day, value: i, to: nextMonth) {
                    days.append(date)
                }
            }
        }
        return days
    }
    
    private func hasAppointments(for date: Date) -> Bool {
        appointments.contains { appointment in
            Calendar.current.isDate(appointment.date, inSameDayAs: date)
        }
    }
}

struct MonthDayCell: View {
    let date: Date
    let isSelected: Bool
    let hasAppointments: Bool
    let isCurrentMonth: Bool
    
    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                if isSelected {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.blue)
                        .frame(width: 32, height: 32)
                }
                Text(dayNumber)
                    .font(.body)
                    .fontWeight(isSelected ? .bold : .regular)
                    .foregroundColor(isSelected ? .white : (isCurrentMonth ? .primary : .gray))
            }
            .frame(height: 32)
            if hasAppointments {
                Circle()
                    .fill(isSelected ? .white : .blue)
                    .frame(width: 5, height: 5)
            } else {
                Spacer().frame(height: 5)
            }
        }
        .frame(height: 40)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 2)
    }
    
    private var dayNumber: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }
}

struct DaySlotsView: View {
    let slots: [TimeSlot]
    var onFreeSlotTap: (TimeSlot) -> Void
    var onDeleteAppointment: ((Appointment) -> Void)? = nil
    var onEditAppointment: ((Appointment) -> Void)? = nil
    var onConductProcedure: ((Appointment) -> Void)? = nil
    
    var body: some View {
        List {
            ForEach(slots) { slot in
                if slot.isFree {
                    Button(action: { onFreeSlotTap(slot) }) {
                        HStack {
                            Text("Вільно")
                                .font(.headline)
                                .foregroundColor(.blue)
                            Spacer()
                            Text("\(timeString(slot.startTime)) – \(timeString(slot.endTime))")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 8)
                    }
                } else if let app = slot.appointment {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(app.clientName)
                                .font(.headline)
                            Spacer()
                            Text("\(timeString(app.startTime)) – \(timeString(app.endTime))")
                                .font(.subheadline)
                                .foregroundColor(.blue)
                        }
                        Text(app.procedures.compactMap { procedure in
                            guard procedure.isComplete else { return nil }
                            return procedure.selectedZones.compactMap { zoneWithPrep in
                                var str = "\(procedure.categoryName) - \(zoneWithPrep.zoneName)"
                                str += " [\(zoneWithPrep.preparationName)]"
                                if procedure.selectedCategory?.usesUnits == true && zoneWithPrep.unitsCount > 1 {
                                    str += " ×\(zoneWithPrep.unitsCount)"
                                }
                                return str
                            }.joined(separator: ", ")
                        }.joined(separator: ", "))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        if !app.comment.isEmpty {
                            Text(app.comment)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .italic()
                        }
                    }
                    .padding(.vertical, 8)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            onDeleteAppointment?(app)
                        } label: {
                            Label("Видалити", systemImage: "trash")
                        }
                        
                        Button {
                            onEditAppointment?(app)
                        } label: {
                            Label("Редагувати", systemImage: "pencil")
                        }
                        .tint(.blue)
                        
                        Button {
                            onConductProcedure?(app)
                        } label: {
                            Label("Провести", systemImage: "stethoscope")
                        }
                        .tint(.green)
                    }
                }
            }
        }
        .listStyle(PlainListStyle())
    }
    private func timeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

#Preview {
    AppointmentsView()
        .environmentObject(ClientsViewModel())
        .environmentObject(AppointmentsViewModel())
} 
