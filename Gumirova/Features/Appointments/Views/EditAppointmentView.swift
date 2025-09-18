//
//  EditAppointmentView.swift
//  Gumirova
//
//  Created by Assistant on 27.12.2024.
//

import SwiftUI

struct EditAppointmentView: View {
    let appointment: Appointment
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack {
                Text("Редагування запису")
                    .font(.title)
                    .padding()
                
                Text("Клієнт: \(appointment.clientName)")
                    .padding()
                
                Text("Час: \(timeString)")
                    .padding()
                
                Spacer()
                
                Button("Закрити") {
                    dismiss()
                }
                .padding()
            }
            .navigationTitle("Редагувати")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private var timeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let start = formatter.string(from: appointment.startTime)
        let end = formatter.string(from: appointment.endTime)
        return "\(start) - \(end)"
    }
}

#Preview {
    EditAppointmentView(appointment: Appointment(
        clientName: "Тест Клієнт",
        date: Date(),
        startTime: Date(),
        endTime: Date().addingTimeInterval(3600),
        amount: 1000
    ))
} 