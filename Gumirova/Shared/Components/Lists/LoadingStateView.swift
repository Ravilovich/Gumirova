import SwiftUI

// Импортируем LoadingState из BaseViewModel

// MARK: - Loading State View
struct LoadingStateView<Content: View>: View {
    let state: LoadingState
    let onRetry: (() -> Void)?
    let content: () -> Content
    
    init(
        state: LoadingState,
        onRetry: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.state = state
        self.onRetry = onRetry
        self.content = content
    }
    
    var body: some View {
        Group {
            switch state {
            case .idle:
                content()
            case .loading:
                LoadingView()
            case .success:
                content()
            case .error(let message):
                ErrorView(message: message, onRetry: onRetry)
            }
        }
    }
}

// MARK: - Loading View
struct LoadingView: View {
    @State private var isAnimating = false
    
    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.3), lineWidth: 4)
                    .frame(width: 50, height: 50)
                
                Circle()
                    .trim(from: 0, to: 0.7)
                    .stroke(Color.blue, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 50, height: 50)
                    .rotationEffect(Angle(degrees: isAnimating ? 360 : 0))
                    .animation(
                        Animation.linear(duration: 1)
                            .repeatForever(autoreverses: false),
                        value: isAnimating
                    )
            }
            
            Text("Завантаження...")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .onAppear {
            isAnimating = true
        }
        .onDisappear {
            isAnimating = false
        }
    }
}

// MARK: - Error View
struct ErrorView: View {
    let message: String
    let onRetry: (() -> Void)?
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.orange)
            
            Text("Помилка")
                .font(.headline)
                .foregroundColor(.primary)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            if let onRetry = onRetry {
                Button("Спробувати ще раз") {
                    onRetry()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
    }
}

// MARK: - Empty State View
// Удалено - теперь используется отдельный файл EmptyStateView.swift

// MARK: - Skeleton Loading View
struct SkeletonView: View {
    @State private var isAnimating = false
    
    var body: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [Color.gray.opacity(0.3), Color.gray.opacity(0.1), Color.gray.opacity(0.3)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .mask(Rectangle())
            .offset(x: isAnimating ? 200 : -200)
            .animation(
                Animation.linear(duration: 1.5)
                    .repeatForever(autoreverses: false),
                value: isAnimating
            )
            .onAppear {
                isAnimating = true
            }
    }
}

// MARK: - Skeleton Row View
struct SkeletonRowView: View {
    var body: some View {
        HStack(spacing: 12) {
            // Avatar skeleton
            Circle()
                .fill(Color.gray.opacity(0.3))
                .frame(width: 44, height: 44)
            
            VStack(alignment: .leading, spacing: 4) {
                // Title skeleton
                SkeletonView()
                    .frame(height: 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                // Subtitle skeleton
                SkeletonView()
                    .frame(height: 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}

// MARK: - Skeleton List View
struct SkeletonListView: View {
    let count: Int
    
    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(0..<count, id: \.self) { _ in
                SkeletonRowView()
            }
        }
    }
}

// MARK: - Progress View
struct ProgressView: View {
    let progress: Double
    let title: String
    let subtitle: String?
    
    init(progress: Double, title: String, subtitle: String? = nil) {
        self.progress = max(0, min(1, progress))
        self.title = title
        self.subtitle = subtitle
    }
    
    var body: some View {
        VStack(spacing: 12) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 8)
                        .cornerRadius(4)
                    
                    Rectangle()
                        .fill(Color.blue)
                        .frame(width: geometry.size.width * progress, height: 8)
                        .cornerRadius(4)
                        .animation(.easeInOut(duration: 0.3), value: progress)
                }
            }
            .frame(height: 8)
            
            Text("\(Int(progress * 100))%")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}

// MARK: - View Extensions
extension View {
    func loadingState(_ state: LoadingState, onRetry: (() -> Void)? = nil) -> some View {
        LoadingStateView(state: state, onRetry: onRetry) {
            self
        }
    }
    
    func skeletonLoading(_ isLoading: Bool, count: Int = 5) -> some View {
        Group {
            if isLoading {
                SkeletonListView(count: count)
            } else {
                self
            }
        }
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: 20) {
        LoadingView()
        
        ErrorView(message: "Не удалось загрузить данные", onRetry: {
            print("Retry tapped")
        })
        
        EmptyStateView(
            systemImage: "person.3",
            title: "Клієнтів не знайдено",
            message: "Додайте першого клієнта або змініть пошук",
            buttonTitle: "Додати клієнта",
            buttonAction: {
                print("Add client tapped")
            }
        )
        
        ProgressView(progress: 0.7, title: "Завантаження", subtitle: "Обробка даних...")
    }
    .padding()
}
