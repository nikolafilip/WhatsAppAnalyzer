import SwiftUI
import Charts

struct ActivityChartsView: View {
    @Environment(\.selectedConversation) var selectedConversation
    @State private var analytics: AnalyticsData?
    @State private var analyticsEngine = AnalyticsEngine()
    @State private var timeFilter: TimeFilter = .allTime
    
    enum TimeFilter: String, CaseIterable {
        case allTime = "All Time"
        case last7Days = "7 Days"
        case last30Days = "30 Days"
        case last90Days = "90 Days"
    }
    
    var body: some View {
        ScrollView {
            if let conversation = selectedConversation,
               let analytics = analytics {
                VStack(alignment: .leading, spacing: 24) {
                    // Time Filter
                    Picker("Time Period", selection: $timeFilter) {
                        ForEach(TimeFilter.allCases, id: \.self) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    
                    // Daily Activity Chart
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Messages per Day")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        Chart {
                            ForEach(filteredDailyActivity.sorted(by: { $0.key < $1.key }), id: \.key) { date, count in
                                BarMark(
                                    x: .value("Date", date),
                                    y: .value("Messages", count)
                                )
                                .foregroundStyle(Color.blue)
                            }
                        }
                        .frame(height: 300)
                        .chartXAxis {
                            AxisMarks(values: .automatic) {
                                AxisGridLine()
                                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                            }
                        }
                        .chartYAxis {
                            AxisMarks { value in
                                AxisGridLine()
                                AxisValueLabel()
                            }
                        }
                    }
                    .padding()
                    .background(Color(.controlBackgroundColor))
                    .cornerRadius(12)
                    
                    // Hourly Activity Chart
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Messages by Hour of Day")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        Chart {
                            ForEach(0..<24, id: \.self) { hour in
                                let count = analytics.hourlyActivity[hour] ?? 0
                                BarMark(
                                    x: .value("Hour", hour),
                                    y: .value("Messages", count)
                                )
                                .foregroundStyle(Color.green)
                            }
                        }
                        .frame(height: 250)
                        .chartXAxis {
                            AxisMarks(values: .stride(by: 2)) { value in
                                AxisGridLine()
                                AxisValueLabel("\(value.as(Int.self) ?? 0):00")
                            }
                        }
                        .chartYAxis {
                            AxisMarks { value in
                                AxisGridLine()
                                AxisValueLabel()
                            }
                        }
                    }
                    .padding()
                    .background(Color(.controlBackgroundColor))
                    .cornerRadius(12)
                    
                    // Monthly Activity Chart
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Messages by Month")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        Chart {
                            ForEach(Array(analytics.monthlyActivity.keys.sorted()), id: \.self) { month in
                                if let count = analytics.monthlyActivity[month] {
                                    BarMark(
                                        x: .value("Month", month),
                                        y: .value("Messages", count)
                                    )
                                    .foregroundStyle(Color.orange)
                                }
                            }
                        }
                        .frame(height: 200)
                        .chartXAxis {
                            AxisMarks { value in
                                AxisGridLine()
                                AxisValueLabel()
                            }
                        }
                        .chartYAxis {
                            AxisMarks { value in
                                AxisGridLine()
                                AxisValueLabel()
                            }
                        }
                    }
                    .padding()
                    .background(Color(.controlBackgroundColor))
                    .cornerRadius(12)
                    
                    // Activity Summary
                    HStack(spacing: 16) {
                        ActivitySummaryCard(
                            title: "Peak Hour",
                            value: peakHour,
                            icon: "clock.fill",
                            color: .green
                        )
                        
                        ActivitySummaryCard(
                            title: "Peak Day",
                            value: peakDay,
                            icon: "calendar.badge.plus",
                            color: .blue
                        )
                        
                        ActivitySummaryCard(
                            title: "Daily Average",
                            value: dailyAverage,
                            icon: "chart.bar.fill",
                            color: .orange
                        )
                    }
                }
                .padding()
            } else {
                EmptyActivityView()
            }
        }
        .navigationTitle("Activity")
        .navigationBarTitleDisplayMode(.large)
        .onAppear {
            loadAnalytics()
        }
        .onChange(of: selectedConversation) { _, _ in
            loadAnalytics()
        }
        .onChange(of: timeFilter) { _, _ in
            // Update filtered data when time filter changes
        }
    }
    
    private var filteredDailyActivity: [Date: Int] {
        guard let analytics = analytics,
              let dateRange = analytics.dateRange else { return [:] }
        
        let calendar = Calendar.current
        let now = Date()
        var startDate = dateRange.start
        
        switch timeFilter {
        case .last7Days:
            startDate = calendar.date(byAdding: .day, value: -7, to: now) ?? now
        case .last30Days:
            startDate = calendar.date(byAdding: .day, value: -30, to: now) ?? now
        case .last90Days:
            startDate = calendar.date(byAdding: .day, value: -90, to: now) ?? now
        case .allTime:
            break
        }
        
        return analytics.dailyActivity.filter { date, _ in
            date >= startDate && date <= now
        }
    }
    
    private var peakHour: String {
        guard let analytics = analytics else { return "N/A" }
        if let mostActive = analytics.hourlyActivity.max(by: { $0.value < $1.value }) {
            return "\(String(format: "%02d", mostActive.key)):00"
        }
        return "N/A"
    }
    
    private var peakDay: String {
        guard let analytics = analytics else { return "N/A" }
        if let mostActive = analytics.dailyActivity.max(by: { $0.value < $1.value }) {
            return mostActive.key.formatted(date: .abbreviated, time: .omitted)
        }
        return "N/A"
    }
    
    private var dailyAverage: String {
        guard let analytics = analytics,
              let dateRange = analytics.dateRange else { return "N/A" }
        
        let days = Calendar.current.dateComponents([.day], from: dateRange.start, to: dateRange.end).day ?? 1
        let average = Double(analytics.totalMessages) / Double(days + 1)
        
        if average >= 1000 {
            return String(format: "%.1fk", average / 1000)
        } else {
            return String(format: "%.0f", average)
        }
    }
    
    private func loadAnalytics() {
        if let conversation = selectedConversation {
            analytics = analyticsEngine.calculateAnalytics(from: conversation)
        } else {
            analytics = nil
        }
    }
}

struct ActivitySummaryCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(value)
                .font(.headline)
                .fontWeight(.semibold)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct EmptyActivityView: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            VStack(spacing: 8) {
                Text("No Activity Data")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Select a conversation to view activity charts")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ActivityChartsView()
        .environment(\.selectedConversation, nil)
}