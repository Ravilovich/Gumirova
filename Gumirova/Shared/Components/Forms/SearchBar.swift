import SwiftUI

// MARK: - Search Bar
struct SearchBar: View {
    @Binding var text: String
    let placeholder: String
    let onSearch: ((String) -> Void)?
    
    @State private var isEditing = false
    @FocusState private var isFocused: Bool
    
    init(
        text: Binding<String>,
        placeholder: String,
        onSearch: ((String) -> Void)? = nil
    ) {
        self._text = text
        self.placeholder = placeholder
        self.onSearch = onSearch
    }
    
    var body: some View {
        HStack(spacing: 8) {
            // Search Icon
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(isEditing ? AppTheme.Colors.primary : .secondary)
                .animation(.easeInOut(duration: 0.2), value: isEditing)
            
            // Text Field
            TextField(placeholder, text: $text)
                .textFieldStyle(PlainTextFieldStyle())
                .focused($isFocused)
                .onChange(of: text) { _, newValue in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isEditing = !newValue.isEmpty
                    }
                    onSearch?(newValue)
                }
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isEditing = true
                    }
                }
            
            // Clear Button
            if !text.isEmpty {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        text = ""
                        isEditing = false
                    }
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField)
                .fill(AppTheme.Colors.secondaryBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField)
                        .stroke(isEditing ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                        .animation(.easeInOut(duration: 0.2), value: isEditing)
                )
        )
        .scaleEffect(isEditing ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isEditing)
        .onChange(of: isFocused) { _, focused in
            withAnimation(.easeInOut(duration: 0.2)) {
                isEditing = focused || !text.isEmpty
            }
        }
    }
}

// MARK: - Debounced Search Bar
struct DebouncedSearchBar: View {
    @Binding var text: String
    let placeholder: String
    let onSearch: (String) -> Void
    
    @State private var debouncedText: String = ""
    @State private var debounceTimer: Timer?
    
    init(
        text: Binding<String>,
        placeholder: String,
        delay: TimeInterval = 0.5,
        onSearch: @escaping (String) -> Void
    ) {
        self._text = text
        self.placeholder = placeholder
        self.onSearch = onSearch
    }
    
    var body: some View {
        SearchBar(text: $text, placeholder: placeholder) { searchText in
            // Отменяем предыдущий таймер
            debounceTimer?.invalidate()
            
            // Создаем новый таймер
            debounceTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { _ in
                debouncedText = searchText
                onSearch(searchText)
            }
        }
    }
}

// MARK: - Filter Search Bar
struct FilterSearchBar<FilterType: Hashable>: View {
    @Binding var text: String
    @Binding var selectedFilter: FilterType?
    let placeholder: String
    let filters: [FilterType]
    let filterTitle: (FilterType) -> String
    let onSearch: ((String, FilterType?) -> Void)?
    
    @State private var showingFilters = false
    
    init(
        text: Binding<String>,
        selectedFilter: Binding<FilterType?>,
        placeholder: String,
        filters: [FilterType],
        filterTitle: @escaping (FilterType) -> String,
        onSearch: ((String, FilterType?) -> Void)? = nil
    ) {
        self._text = text
        self._selectedFilter = selectedFilter
        self.placeholder = placeholder
        self.filters = filters
        self.filterTitle = filterTitle
        self.onSearch = onSearch
    }
    
    var body: some View {
        VStack(spacing: 8) {
            // Search Bar
            SearchBar(text: $text, placeholder: placeholder) { searchText in
                onSearch?(searchText, selectedFilter)
            }
            
            // Filter Chips
            if !filters.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        // All Filter
                        FilterChip(
                            title: "Всі",
                            isSelected: selectedFilter == nil,
                            action: {
                                selectedFilter = nil
                                onSearch?(text, nil)
                            }
                        )
                        
                        // Filter Options
                        ForEach(filters, id: \.self) { filter in
                            FilterChip(
                                title: filterTitle(filter),
                                isSelected: selectedFilter == filter,
                                action: {
                                    selectedFilter = filter
                                    onSearch?(text, filter)
                                }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
}

// MARK: - Filter Chip
struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.blue : Color(.systemGray5))
                )
                .foregroundColor(isSelected ? .white : .primary)
        }
        .buttonStyle(PlainButtonStyle())
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }
}

// MARK: - Advanced Search Bar
struct AdvancedSearchBar: View {
    @Binding var text: String
    let placeholder: String
    let suggestions: [String]
    let onSearch: (String) -> Void
    let onSuggestionTap: (String) -> Void
    
    @State private var showingSuggestions = false
    @State private var selectedSuggestionIndex = 0
    
    var filteredSuggestions: [String] {
        if text.isEmpty {
            return suggestions
        } else {
            return suggestions.filter { $0.localizedCaseInsensitiveContains(text) }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Search Bar
            SearchBar(text: $text, placeholder: placeholder) { searchText in
                showingSuggestions = !searchText.isEmpty && !filteredSuggestions.isEmpty
                onSearch(searchText)
            }
            .onTapGesture {
                showingSuggestions = !text.isEmpty && !filteredSuggestions.isEmpty
            }
            
            // Suggestions
            if showingSuggestions && !filteredSuggestions.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(filteredSuggestions.enumerated()), id: \.offset) { index, suggestion in
                        Button(action: {
                            text = suggestion
                            showingSuggestions = false
                            onSuggestionTap(suggestion)
                        }) {
                            HStack {
                                Image(systemName: "magnifyingglass")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                Text(suggestion)
                                    .font(.subheadline)
                                    .foregroundColor(.primary)
                                
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(
                                Rectangle()
                                    .fill(index == selectedSuggestionIndex ? Color(.systemGray5) : Color.clear)
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        if index < filteredSuggestions.count - 1 {
                            Divider()
                                .padding(.leading, 40)
                        }
                    }
                }
                .background(Color(.systemBackground))
                .cornerRadius(8)
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                .transition(.opacity.combined(with: .move(edge: .top)))
                .animation(.easeInOut(duration: 0.2), value: showingSuggestions)
            }
        }
        .onTapGesture {
            showingSuggestions = false
        }
    }
}

// MARK: - View Extensions
extension View {
    func searchBar(
        text: Binding<String>,
        placeholder: String,
        onSearch: ((String) -> Void)? = nil
    ) -> some View {
        SearchBar(text: text, placeholder: placeholder, onSearch: onSearch)
    }
    
    func debouncedSearchBar(
        text: Binding<String>,
        placeholder: String,
        delay: TimeInterval = 0.5,
        onSearch: @escaping (String) -> Void
    ) -> some View {
        DebouncedSearchBar(text: text, placeholder: placeholder, delay: delay, onSearch: onSearch)
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: 20) {
        SearchBar(text: .constant(""), placeholder: "Пошук...")
        
        DebouncedSearchBar(
            text: .constant(""),
            placeholder: "Debounced пошук...",
            onSearch: { text in
                print("Search: \(text)")
            }
        )
        
        FilterSearchBar(
            text: .constant(""),
            selectedFilter: .constant(nil),
            placeholder: "Фільтрований пошук...",
            filters: ["Клієнти", "Записи", "Товари"],
            filterTitle: { $0 }
        ) { text, filter in
            print("Search: \(text), Filter: \(filter?.description ?? "none")")
        }
        
        AdvancedSearchBar(
            text: .constant(""),
            placeholder: "Розширений пошук...",
            suggestions: ["Клієнт 1", "Клієнт 2", "Запис 1", "Товар 1"],
            onSearch: { text in
                print("Search: \(text)")
            },
            onSuggestionTap: { suggestion in
                print("Suggestion: \(suggestion)")
            }
        )
    }
    .padding()
} 