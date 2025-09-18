//
//  ConductProcedureView.swift
//  Gumirova
//
//  Created by AI Assistant on 12.07.2024.
//

import SwiftUI

struct ConductProcedureView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var adminViewModel: AdminViewModel
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    @Binding var appointment: Appointment
    
    @State private var procedureResults: [ProcedureResult] = []
    @State private var showAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationView {
            Form {
                appointmentInfoSection
                proceduresSection
                summarySection
            }
            .navigationTitle("Провести процедуру")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Завершити") {
                        conductProcedure()
                    }
                    .disabled(!canComplete)
                }
            }
            .alert("Увага", isPresented: $showAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(alertMessage)
            }
        }
        .onAppear {
            setupProcedureResults()
        }
    }
    
    // MARK: - Информация о записи
    private var appointmentInfoSection: some View {
        Section("Інформація про запис") {
            HStack {
                VStack(alignment: .leading) {
                    Text("Клієнт")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(appointment.clientName)
                        .font(.headline)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text("Дата і час")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(appointment.startTime, style: .date)
                        .font(.subheadline)
                    Text(appointment.startTime, style: .time)
                        .font(.subheadline)
                }
            }
            .padding(.vertical, 4)
        }
    }
    
    // MARK: - Секция процедур
    private var proceduresSection: some View {
        Section("Процедури") {
            ForEach(procedureResults.indices, id: \.self) { index in
                ProcedureResultRow(
                    result: $procedureResults[index],
                    adminViewModel: adminViewModel
                )
            }
        }
    }
    
    // MARK: - Сводка
    private var summarySection: some View {
        Section("Підсумок") {
            HStack {
                Text("Загальна вартість:")
                    .fontWeight(.medium)
                Spacer()
                Text("₴\(String(format: "%.2f", totalAmount))")
                    .fontWeight(.bold)
                    .foregroundColor(.green)
            }
            
            HStack {
                Text("Загальний прибуток:")
                    .fontWeight(.medium)
                Spacer()
                Text("₴\(String(format: "%.2f", totalProfit))")
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
            }
        }
    }
    
    // MARK: - Computed Properties
    private var canComplete: Bool {
        procedureResults.allSatisfy { $0.actualAmount > 0 }
    }
    
    private var totalAmount: Double {
        procedureResults.reduce(0) { $0 + $1.totalPrice }
    }
    
    private var totalProfit: Double {
        procedureResults.reduce(0) { $0 + $1.profit }
    }
    
    // MARK: - Methods
    private func setupProcedureResults() {
        procedureResults = appointment.procedures.compactMap { procedure in
            guard procedure.isComplete else { return nil }
            
            var results: [ProcedureResult] = []
            
            for zoneWithPrep in procedure.selectedZones where zoneWithPrep.isComplete {
                guard let stockItem = findStockItem(for: zoneWithPrep.selectedPreparation) else { continue }
                
                let result = ProcedureResult(
                    id: UUID(),
                    procedureName: "\(procedure.categoryName) - \(zoneWithPrep.zoneName)",
                    stockItem: stockItem,
                    zone: zoneWithPrep.zone,
                    selectedPreparation: zoneWithPrep.selectedPreparation,
                    plannedAmount: Double(zoneWithPrep.unitsCount),
                    actualAmount: Double(zoneWithPrep.unitsCount) // Начальное значение
                )
                
                results.append(result)
            }
            
            return results.isEmpty ? nil : results.first // 🔧 ИСПРАВЛЕНО: Возвращаем результат или nil
        }.compactMap { $0 } // 🔧 ИСПРАВЛЕНО: Убираем nil значения
    }
    
    private func findStockItem(for preparation: ZonePreparation?) -> StockItem? {
        guard let preparation = preparation else { return nil }
        return adminViewModel.stockItems.first { $0.id == preparation.stockItemId }
    }
    
    private func conductProcedure() {
        guard canComplete else {
            alertMessage = "Вкажіть фактичну кількість для всіх процедур"
            showAlert = true
            return
        }
        
        // Производим списание препаратов
        for result in procedureResults {
            deductStock(for: result)
        }
        
        // Обновляем статус записи
        // appointment.status = .completed // Добавим позже
        
        // 🔥 УДАЛЕНО: createClientBalances() - убираем остатки клиентов
        
        // Сохраняем изменения
        adminViewModel.saveData()
        
        dismiss()
    }
    
    private func deductStock(for result: ProcedureResult) {
        guard let stockIndex = adminViewModel.stockItems.firstIndex(where: { $0.id == result.stockItem.id }) else { return }
        
        // 🔧 ИСПРАВЛЕНО: Всегда списываем фактическое количество
        let amountToDeduct = Int(result.actualAmount)
        
        adminViewModel.stockItems[stockIndex].currentStock -= amountToDeduct
        
        // Создаем транзакцию списания
        let transaction = StockTransaction(
            id: UUID(),
            stockItemId: result.stockItem.id,
            type: .consumption,
            quantity: amountToDeduct,
            reason: "Проведення процедури: \(result.procedureName)",
            clientId: findClientId(),
            visitId: UUID() // Можно связать с конкретным визитом
        )
        
        adminViewModel.stockTransactions.append(transaction)
    }
    
    // 🔥 УДАЛЕНО: createClientBalances() - функция больше не нужна
    
    private func findClientId() -> UUID? {
        return clientsViewModel.clients.first { "\($0.firstName) \($0.lastName)" == appointment.clientName }?.id
    }
}

// MARK: - ProcedureResult Model
struct ProcedureResult: Identifiable {
    let id: UUID
    let procedureName: String
    let stockItem: StockItem
    let zone: ProcedureZone
    let selectedPreparation: ZonePreparation? // 🔧 ИСПРАВЛЕНО: Добавляем препарат для доступа к цене
    var plannedAmount: Double
    var actualAmount: Double
    // 🔥 УДАЛЕНО: pricingType - только фиксированная цена процедуры
    
    var totalPrice: Double {
        // 🔧 ИСПРАВЛЕНО: Используем только фиксированную цену процедуры
        return selectedPreparation?.procedurePrice ?? 0
    }
    
    var profit: Double {
        // 🔧 ИСПРАВЛЕНО: Прибыль = цена процедуры - себестоимость использованных единиц
        let procedurePrice = selectedPreparation?.procedurePrice ?? 0
        return procedurePrice - (actualAmount * stockItem.costPerUnit)
    }
    
    var remainingAmount: Double {
        max(0, plannedAmount - actualAmount)
    }
}

// MARK: - ProcedureResultRow
struct ProcedureResultRow: View {
    @Binding var result: ProcedureResult
    let adminViewModel: AdminViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Заголовок процедуры
            HStack {
                VStack(alignment: .leading) {
                    Text(result.procedureName)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Text(result.stockItem.name)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text("₴\(String(format: "%.0f", result.totalPrice))")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.green)
            }
            
            // Поле ввода фактического количества
            VStack(alignment: .leading, spacing: 4) {
                Text("Фактично використано:")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                HStack {
                    TextField("0", value: $result.actualAmount, format: .number)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 80)
                    
                    Text(result.stockItem.unitType.displayName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    // 🔧 ИСПРАВЛЕНО: Всегда показываем прибыль для фиксированной цены
                    Text("Прибуток: ₴\(String(format: "%.0f", result.profit))")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            
            // 🔥 УДАЛЕНО: Остаток для филеров - больше не нужен
            
            Divider()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ConductProcedureView(appointment: .constant(Appointment(
        clientName: "Анна Іванова",
        date: Date(),
        startTime: Date(),
        endTime: Date(),
        amount: 4900,
        procedures: []
    )))
    .environmentObject(AdminViewModel())
    .environmentObject(ClientsViewModel())
} 