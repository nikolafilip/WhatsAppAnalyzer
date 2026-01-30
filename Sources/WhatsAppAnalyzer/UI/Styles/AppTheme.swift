import SwiftUI

struct AppColors {
    // Primary WhatsApp-like green
    static let primary = Color(red: 0.07, green: 0.71, blue: 0.34)
    static let primaryDark = Color(red: 0.06, green: 0.56, blue: 0.27)
    static let primaryLight = Color(red: 0.52, green: 0.87, blue: 0.70)
    
    // Background colors
    static let background = Color(NSColor.windowBackgroundColor)
    static let secondaryBackground = Color(NSColor.controlBackgroundColor)
    static let cardBackground = Color.white
    
    // Text colors
    static let primaryText = Color.primary
    static let secondaryText = Color.secondary
    static let mutedText = Color(red: 0.6, green: 0.6, blue: 0.6)
    
    // Status colors
    static let success = Color.green
    static let warning = Color.orange
    static let error = Color.red
    static let info = Color.blue
}

struct AppFonts {
    static let largeTitle = Font.largeTitle.weight(.bold)
    static let title = Font.title2.weight(.semibold)
    static let headline = Font.headline.weight(.medium)
    static let subheadline = Font.subheadline
    static let body = Font.body
    static let caption = Font.caption
    static let footnote = Font.footnote
}

struct AppSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 48
}

struct AppCornerRadius {
    static let small: CGFloat = 4
    static let medium: CGFloat = 8
    static let large: CGFloat = 12
    static let extraLarge: CGFloat = 16
}

struct AppShadow {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
    
    static let light = AppShadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    static let medium = AppShadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
    static let heavy = AppShadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
}

struct AppMetrics {
    static let sidebarWidth: CGFloat = 280
    static let toolbarHeight: CGFloat = 44
    static let cardMinHeight: CGFloat = 120
    static let chartHeight: CGFloat = 300
}