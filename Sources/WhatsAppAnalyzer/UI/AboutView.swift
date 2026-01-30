import SwiftUI

struct AboutView: View {
    var body: some View {
        VStack(spacing: AppSpacing.lg) {
            // App Icon
            Image(systemName: "chart.bar.doc.horizontal")
                .font(.system(size: 64))
                .foregroundColor(AppColors.primary)
                .frame(width: 128, height: 128)
                .background(
                    RoundedRectangle(cornerRadius: AppCornerRadius.large)
                        .fill(AppColors.cardBackground)
                        .shadow(
                            color: AppShadow.medium.color,
                            radius: AppShadow.medium.radius,
                            x: AppShadow.medium.x,
                            y: AppShadow.medium.y
                        )
                )
            
            // App Name
            Text("WhatsApp Analyzer")
                .font(AppFonts.largeTitle)
                .foregroundColor(AppColors.primaryText)
            
            // Version
            Text("Version 1.0 (MVP)")
                .font(AppFonts.subheadline)
                .foregroundColor(AppColors.secondaryText)
            
            Divider()
                .padding(.horizontal, AppSpacing.xl)
            
            // Description
            Text("A native macOS app for analyzing WhatsApp conversation exports")
                .font(AppFonts.body)
                .foregroundColor(AppColors.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, AppSpacing.xl)
            
            // Features
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Label("Import WhatsApp TXT and ZIP exports", systemImage: "square.and.arrow.down")
                Label("View conversation analytics and statistics", systemImage: "chart.bar")
                Label("Analyze participant activity", systemImage: "person.2")
                Label("Export data as JSON or PDF", systemImage: "square.and.arrow.up")
            }
            .font(AppFonts.body)
            .foregroundColor(AppColors.primaryText)
            .padding(.vertical, AppSpacing.md)
            
            Divider()
                .padding(.horizontal, AppSpacing.xl)
            
            // Tech Stack
            VStack(spacing: AppSpacing.xs) {
                Text("Built with")
                    .font(AppFonts.caption)
                    .foregroundColor(AppColors.mutedText)
                
                HStack(spacing: AppSpacing.md) {
                    Label("SwiftUI", systemImage: "swift")
                    Label("SwiftData", systemImage: "externaldrive")
                    Label("Swift Charts", systemImage: "chart.line.uptrend.xyaxis")
                }
                .font(AppFonts.caption)
                .foregroundColor(AppColors.secondaryText)
            }
            
            Spacer()
            
            // Copyright
            Text("© 2026 WhatsApp Analyzer")
                .font(AppFonts.footnote)
                .foregroundColor(AppColors.mutedText)
        }
        .padding(AppSpacing.xl)
        .frame(width: 500, height: 500)
        .background(AppColors.background)
    }
}

#Preview {
    AboutView()
}
