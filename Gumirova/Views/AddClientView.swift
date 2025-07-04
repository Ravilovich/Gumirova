import SwiftUI

struct AddClientView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var clients: [Client]
    var onSave: ((Client) -> Void)? = nil
    
    // Поля формы
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var instagram = ""
    @State private var birthDateValue = Date()
    @State private var hasBirthDate = false
    @State private var country = Locale.current.localizedString(forRegionCode: Locale.current.region?.identifier ?? "UA") ?? "Україна"
    @State private var city = ""
    @State private var npAddress = ""
    @State private var comment = ""
    @State private var photo: UIImage? = nil
    @State private var showImagePicker = false
    @State private var showAlert = false
    
    var isFormValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !phone.trimmingCharacters(in: .whitespaces).isEmpty
    }
    
    var body: some View {
        NavigationStack {
            Form {
                // Фото клиента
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

                Section(header: Text("ОСНОВНА ІНФОРМАЦІЯ").foregroundColor(.secondary)) {
                    TextField("Ім'я", text: $firstName)
                    TextField("Прізвище", text: $lastName)
                    TextField("Телефон", text: $phone)
                        .keyboardType(.phonePad)
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                    TextField("Instagram", text: $instagram)
                        .autocapitalization(.none)
                }

                Section(header: Text("ДОДАТКОВО").foregroundColor(.secondary)) {
                    Toggle("Вказати дату народження", isOn: $hasBirthDate)
                    if hasBirthDate {
                        DatePicker("Дата народження", selection: $birthDateValue, displayedComponents: .date)
                            .datePickerStyle(.compact)
                    }
                    TextField("Країна", text: $country)
                    TextField("Місто", text: $city)
                    TextField("Адреса НП", text: $npAddress)
                    TextField("Коментар", text: $comment)
                }
            }
            .navigationTitle("Додати клієнта")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти клієнта") {
                        if isFormValid {
                            saveClient()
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
    
    private func saveClient() {
        let newClient = Client(
            id: UUID(),
            firstName: firstName,
            lastName: lastName,
            phone: phone,
            email: email.isEmpty ? nil : email,
            instagram: instagram.isEmpty ? nil : instagram,
            birthDate: hasBirthDate ? birthDateValue : nil,
            country: country,
            city: city,
            npAddress: npAddress,
            comment: comment.isEmpty ? nil : comment,
            photoURL: nil, // Для Supabase интеграции позже
            photoData: photo?.jpegData(compressionQuality: 0.8), // Сохраняем фото локально
            visits: [],
            purchases: []
        )
        clients.append(newClient)
        onSave?(newClient)
        dismiss()
    }
} 