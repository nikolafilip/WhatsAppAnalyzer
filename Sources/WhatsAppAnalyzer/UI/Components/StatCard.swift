import SwiftUI

struct StatCard: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text(title)
                .font(AppFonts.caption)
                .foregroundColor(AppColors.secondaryText)
            Text(value)
                .font(AppFonts.title)
                .foregroundColor(AppColors.primaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.md)
        .background(AppColors.cardBackground)
        .cornerRadius(AppCornerRadius.medium)
        .shadow(color: AppShadow.light.color, radius: AppShadow.light.radius, x: AppShadow.light.x, y: AppShadow.light.y)
    }
}