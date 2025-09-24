import SwiftUI

struct AddClientView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var clientsViewModel: ClientsViewModel
    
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
    @State private var alertMessage = ""
    @State private var isLoading = false
    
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
                    TextField("Коментар", text: $comment)
                        .textInputAutocapitalization(.sentences)
                }
            }
            .navigationTitle("Додати клієнта")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") { 
                        dismiss() 
                    }
                    .disabled(isLoading)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task {
                            await saveClient()
                        }
                    } label: {
                        if isLoading {
                            HStack {
                                SwiftUI.ProgressView()
                                    .scaleEffect(0.8)
                                Text("Збереження...")
                            }
                        } else {
                            Text("Зберегти")
                        }
                    }
                    .disabled(!isFormValid || isLoading)
                }
            }
            .alert("Помилка", isPresented: $showAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    private func saveClient() async {
        guard isFormValid else {
            alertMessage = "Будь ласка, заповніть обов'язкові поля: ім'я, прізвище, телефон."
            showAlert = true
            return
        }
        
        isLoading = true
        
        let newClient = Client(
            id: UUID(),
            firstName: firstName.trimmingCharacters(in: .whitespacesAndNewlines),
            lastName: lastName.trimmingCharacters(in: .whitespacesAndNewlines),
            phone: phone.trimmingCharacters(in: .whitespacesAndNewlines),
            email: email.isEmpty ? nil : email.trimmingCharacters(in: .whitespacesAndNewlines),
            instagram: instagram.isEmpty ? nil : instagram.trimmingCharacters(in: .whitespacesAndNewlines),
            birthDate: birthDateValue,
            country: country.trimmingCharacters(in: .whitespacesAndNewlines),
            city: city.trimmingCharacters(in: .whitespacesAndNewlines),
            npAddress: npAddress.trimmingCharacters(in: .whitespacesAndNewlines),
            comment: comment.isEmpty ? nil : comment.trimmingCharacters(in: .whitespaces),
            photoURL: nil, // Для Supabase интеграции позже
            photoData: photo?.jpegData(compressionQuality: 0.8), // Сохраняем фото локально
            visits: [],
            purchases: []
        )
        
        // Проверим клиента перед добавлением
        let validationResult = clientsViewModel.validateClient(newClient)
        
        if validationResult.isValid {
            await clientsViewModel.addClient(newClient)
            isLoading = false
            print("✅ Клиент успешно создан")
            dismiss()
        } else {
            isLoading = false
            alertMessage = validationResult.errors.first ?? "Неизвестная ошибка"
            showAlert = true
        }
    }
} 
