import SwiftUI
import SwiftData
import Charts

struct ParticipantsView: View {
    @Environment(\.selectedConversation) var selectedConversation
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        Group {
            if let conversation = selectedConversation {
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(participantStats, id: \.participant.id) { stats in
                            ParticipantStatsCard(stats: stats)
                        }
                    }
                    .padding()
                }
            } else {
                VStack {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text("Select a conversation")
                        .font(.headline)
                    Text("Choose a conversation to view participant statistics")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle("Participants")
    }
    
    private var participantStats: [ParticipantStats] {
        guard let conversation = selectedConversation else { return [] }
        
        return conversation.participants.compactMap { participant in
            let participantMessages = conversation.messages.filter { $0.sender == participant.name }
            let textMessages = participantMessages.filter { $0.messageType == .text }
            let mediaMessages = participantMessages.filter { $0.messageType == .media }
            let deletedMessages = participantMessages.filter { $0.messageType == .deleted }
            
            let totalWords = textMessages.reduce(0) { total, message in
                let wordCount = message.content.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.count
                return total + wordCount
            }
            
            let messageCount = textMessages.count
            let averageWordsPerMessage = messageCount == 0 ? 0.0 : Double(totalWords) / Double(messageCount)
            
            // Find most active hour
            var hourCounts: [Int: Int] = [:]
            for message in participantMessages {
                let hour = Calendar.current.component(.hour, from: message.timestamp)
                hourCounts[hour, default: 0] += 1
            }
            let mostActiveHour = hourCounts.max(by: { $0.value < $1.value })?.key ?? 0
            
            return ParticipantStats(
                participant: participant,
                totalMessages: participantMessages.count,
                textMessages: textMessages.count,
                mediaMessages: mediaMessages.count,
                deletedMessages: deletedMessages.count,
                totalWords: totalWords,
                averageWordsPerMessage: averageWordsPerMessage,
                mostActiveHour: mostActiveHour,
                hourCounts: hourCounts,
                dailyActivity: calculateDailyActivity(for: participantMessages)
            )
        }.sorted { $0.totalMessages > $1.totalMessages }
    }
    
    private func calculateDailyActivity(for messages: [Message]) -> [Date: Int] {
        var dailyActivity: [Date: Int] = [:]
        let calendar = Calendar.current
        
        for message in messages {
            let day = calendar.startOfDay(for: message.timestamp)
            dailyActivity[day, default: 0] += 1
        }
        
        return dailyActivity
    }
}

struct ParticipantStats: Identifiable {
    let id = UUID()
    let participant: Participant
    let totalMessages: Int
    let textMessages: Int
    let mediaMessages: Int
    let deletedMessages: Int
    let totalWords: Int
    let averageWordsPerMessage: Double
    let mostActiveHour: Int
    let hourCounts: [Int: Int]
    let dailyActivity: [Date: Int]
}

struct ParticipantStatsCard: View {
    let stats: ParticipantStats
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                VStack(alignment: .leading) {
                    Text(stats.participant.name)
                        .font(.headline)
                    Text("\(stats.totalMessages) messages")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button(action: { isExpanded.toggle() }) {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            
            // Main stats
            HStack(spacing: 16) {
                StatCard(
                    title: "Words",
                    value: "\(stats.totalWords)"
                )
                
                StatCard(
                    title: "Media",
                    value: "\(stats.mediaMessages)"
                )
                
                StatCard(
                    title: "Peak Hour",
                    value: "\(stats.mostActiveHour):00"
                )
            }
            
            if isExpanded {
                // Expanded content
                VStack(alignment: .leading, spacing: 12) {
                    Divider()
                    
                    // Hourly activity chart
                    Text("Hourly Activity")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Chart {
                        ForEach(0..<24, id: \.self) { hour in
                            BarMark(
                                x: .value("Hour", hour),
                                y: .value("Messages", stats.hourCounts[hour] ?? 0)
                            )
                            .foregroundStyle(Color.blue.gradient)
                        }
                    }
                    .frame(height: 120)
                    .chartXAxis {
                        AxisMarks(values: .automatic) { value in
                            AxisGridLine()
                            AxisValueLabel {
                                if let hour = value.as(Int.self) {
                                    Text("\(hour)h")
                                        .font(.caption2)
                                }
                            }
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading) { value in
                            AxisGridLine()
                            AxisValueLabel {
                                if let count = value.as(Int.self) {
                                    Text("\(count)")
                                        .font(.caption2)
                                }
                            }
                        }
                    }
                    
                    // Message breakdown
                    HStack(spacing: 24) {
                        VStack(alignment: .leading) {
                            Text("Message Types")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 8, height: 8)
                                Text("Text: \(stats.textMessages)")
                                    .font(.caption)
                            }
                            
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(Color.orange)
                                    .frame(width: 8, height: 8)
                                Text("Media: \(stats.mediaMessages)")
                                    .font(.caption)
                            }
                            
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(Color.red)
                                    .frame(width: 8, height: 8)
                                Text("Deleted: \(stats.deletedMessages)")
                                    .font(.caption)
                            }
                        }
                        
                        Spacer()
                        
                        // Pie chart for message types
                        Chart {
                            if stats.textMessages > 0 {
                                SectorMark(
                                    angle: .value("Text", stats.textMessages),
                                    innerRadius: .ratio(0.5),
                                    angularInset: 2
                                )
                                .foregroundStyle(Color.green)
                                .opacity(0.8)
                            }
                            
                            if stats.mediaMessages > 0 {
                                SectorMark(
                                    angle: .value("Media", stats.mediaMessages),
                                    innerRadius: .ratio(0.5),
                                    angularInset: 2
                                )
                                .foregroundStyle(Color.orange)
                                .opacity(0.8)
                            }
                            
                            if stats.deletedMessages > 0 {
                                SectorMark(
                                    angle: .value("Deleted", stats.deletedMessages),
                                    innerRadius: .ratio(0.5),
                                    angularInset: 2
                                )
                                .foregroundStyle(Color.red)
                                .opacity(0.8)
                            }
                        }
                        .frame(width: 80, height: 80)
                    }
                }
            }
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .cornerRadius(12)
    }
}

#Preview {
    ParticipantsView()
        .environment(\.selectedConversation, createMockConversation())
        .modelContainer(for: [Conversation.self, Message.self, Participant.self], inMemory: true)
}

func createMockConversation() -> Conversation {
    let participant1 = Participant(name: "Alice")
    let participant2 = Participant(name: "Bob")
    
    let conversation = Conversation(
        title: "Group Chat",
        importDate: Date()
    )
    conversation.participants.append(participant1)
    conversation.participants.append(participant2)
    
    // Add some mock messages
    let calendar = Calendar.current
    let today = Date()
    
    for i in 0..<50 {
        let message = Message(
            timestamp: calendar.date(byAdding: .hour, value: -i, to: today) ?? today,
            sender: i % 2 == 0 ? participant1.name : participant2.name,
            content: i % 5 == 0 ? "<Media omitted>" : "This is message number \(i)",
            messageType: i % 5 == 0 ? .media : .text,
            conversation: conversation
        )
        conversation.messages.append(message)
    }
    
    return conversation
}