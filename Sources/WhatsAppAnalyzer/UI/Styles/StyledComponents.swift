import SwiftUI

// MARK: - Reusable Styled Components

struct PrimaryButton: View {
    let title: String
    let action: () -> Void
    let icon: String?
    
    init(title: String, action: @escaping () -> Void, icon: String? = nil) {
        self.title = title
        self.action = action
        self.icon = icon
    }
    
    var body: some View {
        Button(action: action) {
            HStack {
                if let icon = icon {
                    Image(systemName: icon)
                }
                Text(title)
            }
            .font(AppFonts.headline)
            .foregroundColor(.white)
            .padding(.horizontal, AppSpacing.xl + AppSpacing.sm)
            .padding(.vertical, AppSpacing.sm)
            .background(AppColors.primary)
            .cornerRadius(AppCornerRadius.medium)
        }
        .buttonStyle(.plain)
    }
}

struct SecondaryButton: View {
    let title: String
    let action: () -> Void
    let icon: String?
    
    init(title: String, action: @escaping () -> Void, icon: String? = nil) {
        self.title = title
        self.action = action
        self.icon = icon
    }
    
    var body: some View {
        Button(action: action) {
            HStack {
                if let icon = icon {
                    Image(systemName: icon)
                }
                Text(title)
            }
            .font(AppFonts.headline)
            .foregroundColor(AppColors.primary)
            .padding(.horizontal, AppSpacing.xl + AppSpacing.sm)
            .padding(.vertical, AppSpacing.sm)
            .background(AppColors.cardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: AppCornerRadius.medium)
                    .stroke(AppColors.primary, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct CardView<Content: View>: View {
    let content: Content
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .background(AppColors.cardBackground)
        .cornerRadius(AppCornerRadius.medium)
        .shadow(color: AppShadow.light.color, radius: AppShadow.light.radius, x: AppShadow.light.x, y: AppShadow.light.y)
    }
}

struct SectionHeader: View {
    let title: String
    let subtitle: String?
    
    init(title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(title)
                .font(AppFonts.headline)
                .fontWeight(.semibold)
                .foregroundColor(AppColors.primaryText)
            
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(AppFonts.caption)
                    .foregroundColor(AppColors.secondaryText)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: AppSpacing.lg) {
        SectionHeader(title: "Welcome", subtitle: "Get started with your analysis")
        
        HStack(spacing: AppSpacing.md) {
            PrimaryButton(title: "Import", action: {}, icon: "square.and.arrow.down")
            SecondaryButton(title: "Learn More", action: {}, icon: "info.circle")
        }
        
        CardView {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Text("Card Content")
                    .font(AppFonts.body)
                Text("This is a styled card with proper shadows and colors.")
                    .font(AppFonts.caption)
                    .foregroundColor(AppColors.secondaryText)
            }
            .padding(AppSpacing.md)
        }
    }
    .padding(AppSpacing.xl)
    .background(AppColors.background)
}