import SwiftUI

// MARK: - Empty State View
struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String
    let buttonTitle: String?
    let buttonAction: (() -> Void)?
    
    init(
        systemImage: String,
        title: String,
        message: String,
        buttonTitle: String? = nil,
        buttonAction: (() -> Void)? = nil
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.buttonTitle = buttonTitle
        self.buttonAction = buttonAction
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            
            // Icon
            Image(systemName: systemImage)
                .font(.system(size: 64))
                .foregroundColor(.gray)
                .opacity(0.6)
            
            // Title
            Text(title)
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.primaryText)
                .multilineTextAlignment(.center)
            
            // Message
            Text(message)
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            
            // Action Button
            if let buttonTitle = buttonTitle, let buttonAction = buttonAction {
                Button(action: buttonAction) {
                    Text(buttonTitle)
                        .font(AppTheme.Typography.buttonTitle)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                }
                .primaryButtonStyle()
                .buttonStyle(PlainButtonStyle())
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.Colors.background)
    }
}

// MARK: - Empty State Presets
extension EmptyStateView {
    
    // MARK: - Clients Empty State
    static func clientsEmpty(
        buttonTitle: String? = "Додати клієнта",
        buttonAction: (() -> Void)? = nil
    ) -> EmptyStateView {
        return EmptyStateView(
            systemImage: "person.3",
            title: "Клієнтів не знайдено",
            message: "Додайте першого клієнта або змініть пошук",
            buttonTitle: buttonTitle,
            buttonAction: buttonAction
        )
    }
    
    // MARK: - Appointments Empty State
    static func appointmentsEmpty(
        buttonTitle: String? = "Додати запис",
        buttonAction: (() -> Void)? = nil
    ) -> EmptyStateView {
        return EmptyStateView(
            systemImage: "calendar",
            title: "Записів не знайдено",
            message: "Додайте перший запис або змініть дату",
            buttonTitle: buttonTitle,
            buttonAction: buttonAction
        )
    }
    
    // MARK: - Products Empty State
    static func productsEmpty(
        buttonTitle: String? = "Додати товар",
        buttonAction: (() -> Void)? = nil
    ) -> EmptyStateView {
        return EmptyStateView(
            systemImage: "cube.box",
            title: "Товарів не знайдено",
            message: "Додайте перший товар або змініть пошук",
            buttonTitle: buttonTitle,
            buttonAction: buttonAction
        )
    }
    
    // MARK: - Search Empty State
    static func searchEmpty(
        searchTerm: String,
        buttonTitle: String? = "Очистити пошук",
        buttonAction: (() -> Void)? = nil
    ) -> EmptyStateView {
        return EmptyStateView(
            systemImage: "magnifyingglass",
            title: "Нічого не знайдено",
            message: "За пошуком \"\(searchTerm)\" нічого не знайдено",
            buttonTitle: buttonTitle,
            buttonAction: buttonAction
        )
    }
    
    // MARK: - Network Empty State
    static func networkEmpty(
        buttonTitle: String? = "Повторити",
        buttonAction: (() -> Void)? = nil
    ) -> EmptyStateView {
        return EmptyStateView(
            systemImage: "wifi.slash",
            title: "Немає підключення",
            message: "Перевірте підключення до інтернету та спробуйте ще раз",
            buttonTitle: buttonTitle,
            buttonAction: buttonAction
        )
    }
    
    // MARK: - Data Empty State
    static func dataEmpty(
        buttonTitle: String? = "Завантажити",
        buttonAction: (() -> Void)? = nil
    ) -> EmptyStateView {
        return EmptyStateView(
            systemImage: "tray",
            title: "Дані відсутні",
            message: "Спробуйте завантажити дані або додайте їх вручну",
            buttonTitle: buttonTitle,
            buttonAction: buttonAction
        )
    }
    
    // MARK: - Permission Empty State
    static func permissionEmpty(
        permission: String,
        buttonTitle: String? = "Налаштування",
        buttonAction: (() -> Void)? = nil
    ) -> EmptyStateView {
        return EmptyStateView(
            systemImage: "lock.shield",
            title: "Потрібен дозвіл",
            message: "Для роботи потрібен дозвіл на \(permission.lowercased())",
            buttonTitle: buttonTitle,
            buttonAction: buttonAction
        )
    }
}

// MARK: - Empty State Modifier
struct EmptyStateModifier: ViewModifier {
    let isEmpty: Bool
    let emptyState: EmptyStateView
    
    init(isEmpty: Bool, emptyState: EmptyStateView) {
        self.isEmpty = isEmpty
        self.emptyState = emptyState
    }
    
    func body(content: Content) -> some View {
        Group {
            if isEmpty {
                emptyState
            } else {
                content
            }
        }
    }
}

// MARK: - View Extensions
extension View {
    func emptyState(
        isEmpty: Bool,
        emptyState: EmptyStateView
    ) -> some View {
        modifier(EmptyStateModifier(isEmpty: isEmpty, emptyState: emptyState))
    }
    
    func emptyState(
        isEmpty: Bool,
        systemImage: String,
        title: String,
        message: String,
        buttonTitle: String? = nil,
        buttonAction: (() -> Void)? = nil
    ) -> some View {
        let emptyState = EmptyStateView(
            systemImage: systemImage,
            title: title,
            message: message,
            buttonTitle: buttonTitle,
            buttonAction: buttonAction
        )
        return modifier(EmptyStateModifier(isEmpty: isEmpty, emptyState: emptyState))
    }
}

// MARK: - Empty State with Animation
struct AnimatedEmptyStateView: View {
    let emptyState: EmptyStateView
    @State private var isAnimating = false
    
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            
            // Animated Icon
            Image(systemName: emptyState.systemImage)
                .font(.system(size: 64))
                .foregroundColor(.gray)
                .opacity(0.6)
                .scaleEffect(isAnimating ? 1.1 : 1.0)
                .animation(
                    Animation.easeInOut(duration: 2.0)
                        .repeatForever(autoreverses: true),
                    value: isAnimating
                )
            
            // Title
            Text(emptyState.title)
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
                .multilineTextAlignment(.center)
            
            // Message
            Text(emptyState.message)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            
            // Action Button
            if let buttonTitle = emptyState.buttonTitle, let buttonAction = emptyState.buttonAction {
                Button(action: buttonAction) {
                    Text(buttonTitle)
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.blue)
                        .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle())
                .scaleEffect(isAnimating ? 1.05 : 1.0)
                .animation(
                    Animation.easeInOut(duration: 1.5)
                        .repeatForever(autoreverses: true),
                    value: isAnimating
                )
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .onAppear {
            isAnimating = true
        }
    }
}

// MARK: - Empty State with Custom Content
struct CustomEmptyStateView<CustomContent: View>: View {
    let systemImage: String
    let title: String
    let message: String
    let customContent: CustomContent
    
    init(
        systemImage: String,
        title: String,
        message: String,
        @ViewBuilder customContent: () -> CustomContent
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.customContent = customContent()
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            
            // Icon
            Image(systemName: systemImage)
                .font(.system(size: 64))
                .foregroundColor(.gray)
                .opacity(0.6)
            
            // Title
            Text(title)
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
                .multilineTextAlignment(.center)
            
            // Message
            Text(message)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            
            // Custom Content
            customContent
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: 20) {
        EmptyStateView.clientsEmpty()
        
        EmptyStateView.appointmentsEmpty()
        
        EmptyStateView.searchEmpty(searchTerm: "тест")
    }
} 