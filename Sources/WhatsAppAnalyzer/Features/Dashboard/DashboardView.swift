import SwiftUI

struct DashboardView: View {
    @Environment(\.selectedConversation) var selectedConversation
    @State private var analytics: AnalyticsData?
    @State private var analyticsEngine = AnalyticsEngine()
    
    var body: some View {
        ScrollView {
            if let conversation = selectedConversation,
               let analytics = analytics {
                VStack(alignment: .leading, spacing: AppSpacing.xl) {
                    // Header
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Text(conversation.title)
                            .font(AppFonts.largeTitle)
                            .fontWeight(.bold)
                        
                        if let dateRange = analytics.dateRange {
                            Text("\(dateRange.start.formatted(date: .abbreviated, time: .omitted)) - \(dateRange.end.formatted(date: .abbreviated, time: .omitted))")
                                .font(AppFonts.subheadline)
                                .foregroundColor(AppColors.secondaryText)
                        }
                    }
                    .padding(.bottom, AppSpacing.sm)
                    
                    // Overview Cards
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: AppSpacing.md) {
                        StatCard(title: "Total Messages", value: "\(analytics.totalMessages)")
                        StatCard(title: "Participants", value: "\(analytics.messagesByParticipant.count)")
                        StatCard(title: "Words", value: "\(analytics.wordCount)")
                        StatCard(title: "Emojis", value: "\(analytics.emojiCount)")
                        StatCard(title: "Media Files", value: "\(analytics.mediaCount)")
                        StatCard(title: "Deleted Messages", value: "\(analytics.deletedCount)")
                    }
                    
                    // Top Participants
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Most Active Participants")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        VStack(spacing: 8) {
                            ForEach(Array(analytics.messagesByParticipant.sorted(by: { $0.value > $1.value }).prefix(5).enumerated()), id: \.element.key) { index, participant in
                                ParticipantRow(
                                    rank: index + 1,
                                    name: participant.key,
                                    messageCount: participant.value,
                                    totalMessages: analytics.totalMessages
                                )
                            }
                        }
                    }
                    .padding()
                    .background(Color(.controlBackgroundColor))
                    .cornerRadius(12)
                    
                    // Activity Summary
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Activity Summary")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        HStack(spacing: 24) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Most Active Hour")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                if let mostActive = analytics.hourlyActivity.max(by: { $0.value < $1.value }) {
                                    Text("\(String(format: "%02d", mostActive.key)):00")
                                        .font(.title3)
                                        .fontWeight(.semibold)
                                }
                            }
                            
                            Divider()
                                .frame(height: 40)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Most Active Day")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                if let mostActive = analytics.dailyActivity.max(by: { $0.value < $1.value }) {
                                    Text(mostActive.key.formatted(date: .abbreviated, time: .omitted))
                                        .font(.title3)
                                        .fontWeight(.semibold)
                                }
                            }
                            
                            Divider()
                                .frame(height: 40)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Avg Messages/Day")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                if let dateRange = analytics.dateRange {
                                    let days = Calendar.current.dateComponents([.day], from: dateRange.start, to: dateRange.end).day ?? 1
                                    let average = Double(analytics.totalMessages) / Double(days + 1)
                                    Text(String(format: "%.1f", average))
                                        .font(.title3)
                                        .fontWeight(.semibold)
                                }
                            }
                        }
                    }
                    .padding()
                    .background(Color(.controlBackgroundColor))
                    .cornerRadius(12)
                }
                .padding()
            } else {
                EmptyDashboardView()
            }
        }
        .navigationTitle("Dashboard")
        .onAppear {
            loadAnalytics()
        }
        .onChange(of: selectedConversation) { _, _ in
            loadAnalytics()
        }
    }
    
    private func loadAnalytics() {
        if let conversation = selectedConversation {
            var analyticsData = analyticsEngine.calculateAnalytics(from: conversation)
            
            // Count actual media files from the media folder if available
            let actualMediaCount = getActualMediaCount(for: conversation)
            if actualMediaCount > 0 {
                // Create new analytics with actual media count
                analyticsData = AnalyticsData(
                    totalMessages: analyticsData.totalMessages,
                    messagesByParticipant: analyticsData.messagesByParticipant,
                    dateRange: analyticsData.dateRange,
                    hourlyActivity: analyticsData.hourlyActivity,
                    dailyActivity: analyticsData.dailyActivity,
                    monthlyActivity: analyticsData.monthlyActivity,
                    wordCount: analyticsData.wordCount,
                    emojiCount: analyticsData.emojiCount,
                    mediaCount: actualMediaCount,
                    deletedCount: analyticsData.deletedCount,
                    systemCount: analyticsData.systemCount
                )
            }
            
            analytics = analyticsData
        } else {
            analytics = nil
        }
    }
    
    private func getActualMediaCount(for conversation: Conversation) -> Int {
        guard let mediaPath = conversation.mediaFolderPath else { return 0 }
        
        let mediaURL = URL(fileURLWithPath: mediaPath)
        guard FileManager.default.fileExists(atPath: mediaPath) else { return 0 }
        
        do {
            let files = try FileManager.default.contentsOfDirectory(at: mediaURL, includingPropertiesForKeys: nil)
            let mediaExtensions = Set(["jpg", "jpeg", "png", "gif", "webp", "mp4", "mov", "heic", "heif", "mp3", "m4a", "opus", "pdf", "doc", "docx"])
            return files.filter { mediaExtensions.contains($0.pathExtension.lowercased()) }.count
        } catch {
            return 0
        }
    }
}

struct ParticipantRow: View {
    let rank: Int
    let name: String
    let messageCount: Int
    let totalMessages: Int
    
    var percentage: Double {
        guard totalMessages > 0 else { return 0 }
        return (Double(messageCount) / Double(totalMessages)) * 100
    }
    
    var body: some View {
        HStack {
            Text("\(rank)")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 20)
            
            Text(name)
                .font(.body)
                .lineLimit(1)
            
            Spacer()
            
            Text("\(messageCount)")
                .font(.body)
                .fontWeight(.medium)
            
            Text(String(format: "%.1f%%", percentage))
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 50, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }
}

struct EmptyDashboardView: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            VStack(spacing: 8) {
                Text("No Conversation Selected")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Select a conversation from the sidebar to view analytics")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    DashboardView()
        .environment(\.selectedConversation, nil)
}