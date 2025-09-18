import SwiftUI
import Combine

// MARK: - Text Field Modifiers
struct StandardTextFieldModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField)
                    .fill(AppTheme.Colors.secondaryBackground)
            )
    }
}

struct ErrorTextFieldModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField)
                    .fill(AppTheme.Colors.secondaryBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField)
                    .stroke(Color.red, lineWidth: 1)
            )
    }
}

// MARK: - Custom Text Field
struct CustomTextField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let icon: String?
    let keyboardType: UIKeyboardType
    let textContentType: UITextContentType?
    let autocapitalization: TextInputAutocapitalization
    let validationResult: ValidationResult?
    let isSecure: Bool
    
    @FocusState private var isFocused: Bool
    @State private var showPassword: Bool = false
    
    init(
        title: String,
        placeholder: String,
        text: Binding<String>,
        icon: String? = nil,
        keyboardType: UIKeyboardType = .default,
        textContentType: UITextContentType? = nil,
        autocapitalization: TextInputAutocapitalization = .sentences,
        validationResult: ValidationResult? = nil,
        isSecure: Bool = false
    ) {
        self.title = title
        self.placeholder = placeholder
        self._text = text
        self.icon = icon
        self.keyboardType = keyboardType
        self.textContentType = textContentType
        self.autocapitalization = autocapitalization
        self.validationResult = validationResult
        self.isSecure = isSecure
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Title
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            // Text Field
            HStack(spacing: 12) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                        .frame(width: 20)
                }
                
                Group {
                    if isSecure && !showPassword {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                    }
                }
                .textContentType(textContentType)
                .keyboardType(keyboardType)
                .textInputAutocapitalization(autocapitalization)
                .focused($isFocused)
                
                if isSecure {
                    Button(action: {
                        showPassword.toggle()
                    }) {
                        Image(systemName: showPassword ? "eye.slash" : "eye")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField)
                    .fill(AppTheme.Colors.secondaryBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField)
                    .stroke(
                        validationResult?.isValid == false ? Color.red : 
                        isFocused ? AppTheme.Colors.primary : Color.clear,
                        lineWidth: 1
                    )
            )
            
            // Validation Error
            if let validationResult = validationResult, !validationResult.isValid {
                Text(validationResult.errors.first ?? "")
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.leading, 4)
            }
        }
    }
}

// MARK: - Phone Text Field
struct PhoneTextField: View {
    let title: String
    @Binding var text: String
    let validationResult: ValidationResult?
    
    @FocusState private var isFocused: Bool
    
    var body: some View {
        CustomTextField(
            title: title,
            placeholder: "+380991234567",
            text: $text,
            icon: "phone",
            keyboardType: .phonePad,
            textContentType: .telephoneNumber,
            validationResult: validationResult
        )
        .onChange(of: text) { _, newValue in
            text = formatPhoneNumber(newValue)
        }
    }
    
    private func formatPhoneNumber(_ phone: String) -> String {
        let cleaned = phone.replacingOccurrences(of: "[^0-9+]", with: "", options: .regularExpression)
        
        if cleaned.hasPrefix("+380") {
            return cleaned
        } else if cleaned.hasPrefix("380") {
            return "+" + cleaned
        } else if cleaned.hasPrefix("0") {
            return "+38" + cleaned
        } else if cleaned.count == 10 {
            return "+38" + cleaned
        }
        
        return cleaned
    }
}

// MARK: - Email Text Field
struct EmailTextField: View {
    let title: String
    @Binding var text: String
    let validationResult: ValidationResult?
    
    var body: some View {
        CustomTextField(
            title: title,
            placeholder: "example@email.com",
            text: $text,
            icon: "envelope",
            keyboardType: .emailAddress,
            textContentType: .emailAddress,
            autocapitalization: .never,
            validationResult: validationResult
        )
    }
}

// MARK: - Password Text Field
struct PasswordTextField: View {
    let title: String
    @Binding var text: String
    let validationResult: ValidationResult?
    
    var body: some View {
        CustomTextField(
            title: title,
            placeholder: "Введіть пароль",
            text: $text,
            icon: "lock",
            textContentType: .password,
            autocapitalization: .never,
            validationResult: validationResult,
            isSecure: true
        )
    }
}

// MARK: - Search Text Field
struct SearchTextField: View {
    let placeholder: String
    @Binding var text: String
    let onSearch: (String) -> Void
    
    @FocusState private var isFocused: Bool
    private let searchDebouncer = Debouncer(delay: 0.5)
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16))
                .foregroundColor(.secondary)
            
            TextField(placeholder, text: $text)
                .textFieldStyle(PlainTextFieldStyle())
                .focused($isFocused)
                .onChange(of: text) { _, newValue in
                    searchDebouncer.debounce {
                        onSearch(newValue)
                    }
                }
            
            if !text.isEmpty {
                Button(action: {
                    text = ""
                    onSearch("")
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField)
                .fill(AppTheme.Colors.secondaryBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField)
                .stroke(isFocused ? AppTheme.Colors.primary : Color.clear, lineWidth: 1)
        )
    }
}

// MARK: - Multi-line Text Field
struct MultiLineTextField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let validationResult: ValidationResult?
    let lineLimit: ClosedRange<Int>
    
    @FocusState private var isFocused: Bool
    
    init(
        title: String,
        placeholder: String,
        text: Binding<String>,
        validationResult: ValidationResult? = nil,
        lineLimit: ClosedRange<Int> = 3...6
    ) {
        self.title = title
        self.placeholder = placeholder
        self._text = text
        self.validationResult = validationResult
        self.lineLimit = lineLimit
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            TextField(placeholder, text: $text, axis: .vertical)
                .lineLimit(lineLimit)
                .textInputAutocapitalization(.sentences)
                .focused($isFocused)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField)
                        .fill(AppTheme.Colors.secondaryBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField)
                        .stroke(
                            validationResult?.isValid == false ? Color.red : 
                            isFocused ? AppTheme.Colors.primary : Color.clear,
                            lineWidth: 1
                        )
                )
            
            if let validationResult = validationResult, !validationResult.isValid {
                Text(validationResult.errors.first ?? "")
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.leading, 4)
            }
        }
    }
}

// MARK: - Number Text Field
struct NumberTextField: View {
    let title: String
    let placeholder: String
    @Binding var value: Double
    let validationResult: ValidationResult?
    let formatter: NumberFormatter
    
    @State private var text: String = ""
    
    init(
        title: String,
        placeholder: String,
        value: Binding<Double>,
        validationResult: ValidationResult? = nil,
        formatter: NumberFormatter = NumberFormatter()
    ) {
        self.title = title
        self.placeholder = placeholder
        self._value = value
        self.validationResult = validationResult
        self.formatter = formatter
        
        // Initialize text with formatted value
        self._text = State(initialValue: formatter.string(from: NSNumber(value: value.wrappedValue)) ?? "")
    }
    
    var body: some View {
        CustomTextField(
            title: title,
            placeholder: placeholder,
            text: $text,
            icon: "number",
            keyboardType: .decimalPad,
            validationResult: validationResult
        )
        .onChange(of: text) { _, newValue in
            if let number = formatter.number(from: newValue) {
                value = number.doubleValue
            }
        }
        .onChange(of: value) { _, newValue in
            text = formatter.string(from: NSNumber(value: newValue)) ?? ""
        }
    }
}

// MARK: - Currency Text Field
struct CurrencyTextField: View {
    let title: String
    @Binding var value: Double
    let validationResult: ValidationResult?
    
    private let formatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "UAH"
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()
    
    var body: some View {
        NumberTextField(
            title: title,
            placeholder: "0.00",
            value: $value,
            validationResult: validationResult,
            formatter: formatter
        )
    }
}

// MARK: - Text Field with Validation
struct ValidatedTextField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let validator: (String) -> ValidationResult
    let icon: String?
    let keyboardType: UIKeyboardType
    
    @State private var validationResult: ValidationResult?
    private let validationDebouncer = Debouncer(delay: 0.5)
    
    init(
        title: String,
        placeholder: String,
        text: Binding<String>,
        validator: @escaping (String) -> ValidationResult,
        icon: String? = nil,
        keyboardType: UIKeyboardType = .default
    ) {
        self.title = title
        self.placeholder = placeholder
        self._text = text
        self.validator = validator
        self.icon = icon
        self.keyboardType = keyboardType
    }
    
    var body: some View {
        CustomTextField(
            title: title,
            placeholder: placeholder,
            text: $text,
            icon: icon,
            keyboardType: keyboardType,
            validationResult: validationResult
        )
        .onChange(of: text) { _, newValue in
            validationDebouncer.debounce {
                validationResult = validator(newValue)
            }
        }
    }
}

// MARK: - Text Field Modifiers
struct TextFieldModifiers {
    static func standardStyle() -> some ViewModifier {
        return StandardTextFieldModifier()
    }
    
    static func errorStyle() -> some ViewModifier {
        return ErrorTextFieldModifier()
    }
}

// MARK: - View Extensions
extension View {
    func textFieldStyle() -> some View {
        modifier(TextFieldModifiers.standardStyle())
    }
    
    func textFieldErrorStyle() -> some View {
        modifier(TextFieldModifiers.errorStyle())
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: 20) {
        CustomTextField(
            title: "Ім'я",
            placeholder: "Введіть ім'я",
            text: .constant(""),
            icon: "person"
        )
        
        PhoneTextField(
            title: "Телефон",
            text: .constant(""),
            validationResult: ValidationResult.failure("Некорректный номер")
        )
        
        EmailTextField(
            title: "Email",
            text: .constant(""),
            validationResult: nil
        )
        
        PasswordTextField(
            title: "Пароль",
            text: .constant(""),
            validationResult: nil
        )
        
        SearchTextField(
            placeholder: "Пошук...",
            text: .constant(""),
            onSearch: { _ in }
        )
        
        MultiLineTextField(
            title: "Коментар",
            placeholder: "Введіть коментар",
            text: .constant("")
        )
        
        CurrencyTextField(
            title: "Ціна",
            value: .constant(100.0),
            validationResult: nil
        )
    }
    .padding()
} 