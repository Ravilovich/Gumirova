//
//  Theme.swift
//  Gumirova
//
//  Created by Architecture Team on 2024.
//

import SwiftUI

// MARK: - App Theme
struct AppTheme {
    
    // MARK: - Colors
    struct Colors {
        // Brand Palette (defaults)
        // primary: #6366F1, secondaryAccent: #8B5CF6
        // success: #22C55E, warning: #F59E0B, error: #EF4444, neutral: #6B7280, backgroundLight: #F8FAFC
        static let primary = Color(red: 99/255, green: 102/255, blue: 241/255)
        static let secondaryAccent = Color(red: 139/255, green: 92/255, blue: 246/255)
        static let primaryLight = primary.opacity(0.9)
        static let primaryDark = Color(red: 79/255, green: 70/255, blue: 229/255)
        
        // Semantic
        static let success = Color(red: 34/255, green: 197/255, blue: 94/255)
        static let warning = Color(red: 245/255, green: 158/255, blue: 11/255)
        static let error = Color(red: 239/255, green: 68/255, blue: 68/255)
        static let neutral = Color(red: 107/255, green: 114/255, blue: 128/255)
        
        // Background Colors
        static let background = Color(UIColor.systemBackground)
        static let secondaryBackground = Color(UIColor.secondarySystemBackground)
        static let tertiaryBackground = Color(UIColor.tertiarySystemBackground)
        
        // Text Colors
        static let primaryText = Color(UIColor.label)
        static let secondaryText = Color(UIColor.secondaryLabel)
        static let tertiaryText = Color(UIColor.tertiaryLabel)
        static let placeholderText = Color(UIColor.placeholderText)
        
        // Semantic Colors
        static let info = primary
        
        // Border Colors
        static let border = Color(UIColor.separator)
        static let lightBorder = Color(UIColor.separator).opacity(0.3)
        
        // Card Colors
        static let cardBackground = Color(UIColor.secondarySystemBackground)
        static let cardShadow = Color.black.opacity(0.08)
        
        // Gradients
        static let primaryGradient = LinearGradient(
            colors: [primary, secondaryAccent],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    // MARK: - Typography
    struct Typography {
        
        // Headlines
        static let largeTitle = Font.largeTitle.weight(.bold)
        static let title1 = Font.title.weight(.semibold)
        static let title2 = Font.title2.weight(.semibold)
        static let title3 = Font.title3.weight(.medium)
        
        // Body Text
        static let body = Font.body
        static let bodyEmphasized = Font.body.weight(.medium)
        static let callout = Font.callout
        static let subheadline = Font.subheadline
        static let footnote = Font.footnote
        static let caption = Font.caption
        
        // Custom Sizes
        static let cardTitle = Font.system(size: 18, weight: .semibold)
        static let buttonTitle = Font.system(size: 16, weight: .medium)
        static let tabTitle = Font.system(size: 12, weight: .medium)
    }
    
    // MARK: - Spacing
    struct Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
        
        // Specific Use Cases
        static let cardPadding: CGFloat = 16
        static let sectionSpacing: CGFloat = 20
        static let buttonHeight: CGFloat = 44
        static let textFieldHeight: CGFloat = 44
    }
    
    // MARK: - Corner Radius
    struct CornerRadius {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        
        // Specific Components
        static let button: CGFloat = 12
        static let card: CGFloat = 16
        static let textField: CGFloat = 8
    }
    
    // MARK: - Shadow
    struct Shadow {
        static let light = Color.black.opacity(0.04)
        static let medium = Color.black.opacity(0.08)
        static let heavy = Color.black.opacity(0.16)
        
        // Shadow Styles
        static func cardShadow() -> some View {
            RoundedRectangle(cornerRadius: CornerRadius.card)
                .fill(Colors.cardBackground)
                .shadow(color: Shadow.light, radius: 8, x: 0, y: 2)
        }
        
        static func buttonShadow() -> some View {
            RoundedRectangle(cornerRadius: CornerRadius.button)
                .fill(Colors.primary)
                .shadow(color: Shadow.medium, radius: 4, x: 0, y: 2)
        }
    }
    
    // MARK: - Animations
    struct Animations {
        static let fast = Animation.easeInOut(duration: 0.2)
        static let medium = Animation.easeInOut(duration: 0.3)
        static let slow = Animation.easeInOut(duration: 0.5)
        
        // Spring Animations
        static let spring = Animation.spring(response: 0.5, dampingFraction: 0.8)
        static let bouncy = Animation.spring(response: 0.3, dampingFraction: 0.6)
    }
}

// MARK: - View Extensions for Theme
extension View {
    
    // Apply card style
    func cardStyle() -> some View {
        self
            .background(AppTheme.Colors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.card))
            .shadow(color: AppTheme.Shadow.light, radius: 8, x: 0, y: 2)
    }
    
    // Apply primary button style
    func primaryButtonStyle() -> some View {
        self
            .foregroundColor(.white)
            .font(AppTheme.Typography.buttonTitle)
            .frame(height: AppTheme.Spacing.buttonHeight)
            .background(AppTheme.Colors.primary)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.button))
    }
    
    // Apply secondary button style  
    func appSecondaryButtonStyle() -> some View {
        self
            .foregroundColor(AppTheme.Colors.primary)
            .font(AppTheme.Typography.buttonTitle)
            .frame(height: AppTheme.Spacing.buttonHeight)
            .background(AppTheme.Colors.secondaryBackground)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.button)
                    .stroke(AppTheme.Colors.primary, lineWidth: 1)
            )
    }
    
    // Apply text field style
    func appTextFieldStyle() -> some View {
        self
            .font(AppTheme.Typography.body)
            .foregroundColor(AppTheme.Colors.primaryText)
            .padding(.horizontal, AppTheme.Spacing.md)
            .frame(height: AppTheme.Spacing.textFieldHeight)
            .background(AppTheme.Colors.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField))
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.textField)
                    .stroke(AppTheme.Colors.border, lineWidth: 1)
            )
    }
    
    // Chip style
    func chipStyle(isSelected: Bool, color: Color = AppTheme.Colors.primary) -> some View {
        self
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(isSelected ? color : AppTheme.Colors.secondaryBackground)
            )
            .foregroundColor(isSelected ? .white : AppTheme.Colors.primaryText)
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: AppTheme.Spacing.lg) {
        Text("App Theme Preview")
            .font(AppTheme.Typography.title1)
            .foregroundColor(AppTheme.Colors.primaryText)
        
        VStack(spacing: AppTheme.Spacing.md) {
            Button("Primary Button") {}
                .primaryButtonStyle()
            
            Button("Secondary Button") {}
                .appSecondaryButtonStyle()
            
            Text("Card Content")
                .padding()
                .cardStyle()
        }
        .padding()
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(AppTheme.Colors.background)
} 