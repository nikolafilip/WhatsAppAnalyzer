import Foundation

struct AnalyticsData {
    let totalMessages: Int
    let messagesByParticipant: [String: Int]
    let dateRange: (start: Date, end: Date)?
    let hourlyActivity: [Int: Int]
    let dailyActivity: [Date: Int]
    let monthlyActivity: [String: Int]
    let wordCount: Int
    let emojiCount: Int
    let mediaCount: Int
    let deletedCount: Int
    let systemCount: Int
}

class AnalyticsEngine {
    
    func calculateAnalytics(from conversation: Conversation) -> AnalyticsData {
        let messages = conversation.messages
        
        let totalMessages = messages.count
        let messagesByParticipant = calculateMessagesByParticipant(messages: messages)
        let dateRange = calculateDateRange(messages: messages)
        let hourlyActivity = calculateHourlyActivity(messages: messages)
        let dailyActivity = calculateDailyActivity(messages: messages)
        let monthlyActivity = calculateMonthlyActivity(messages: messages)
        let wordCount = calculateWordCount(messages: messages)
        let (emojiCount, mediaCount, deletedCount, systemCount) = calculateMessageTypeCounts(messages: messages)
        
        return AnalyticsData(
            totalMessages: totalMessages,
            messagesByParticipant: messagesByParticipant,
            dateRange: dateRange,
            hourlyActivity: hourlyActivity,
            dailyActivity: dailyActivity,
            monthlyActivity: monthlyActivity,
            wordCount: wordCount,
            emojiCount: emojiCount,
            mediaCount: mediaCount,
            deletedCount: deletedCount,
            systemCount: systemCount
        )
    }
    
    func calculateMessageCount(from messages: [Message]) -> Int {
        return messages.count
    }
    
    func calculateMessagesByParticipant(messages: [Message]) -> [String: Int] {
        var counts: [String: Int] = [:]
        for message in messages {
            if !message.sender.isEmpty {
                counts[message.sender, default: 0] += 1
            }
        }
        return counts
    }
    
    func calculateDateRange(messages: [Message]) -> (start: Date, end: Date)? {
        guard !messages.isEmpty else { return nil }
        
        let sortedMessages = messages.sorted { $0.timestamp < $1.timestamp }
        let start = sortedMessages.first!.timestamp
        let end = sortedMessages.last!.timestamp
        
        return (start: start, end: end)
    }
    
    func calculateHourlyActivity(messages: [Message]) -> [Int: Int] {
        var activity: [Int: Int] = [:]
        for message in messages {
            let hour = Calendar.current.component(.hour, from: message.timestamp)
            activity[hour, default: 0] += 1
        }
        return activity
    }
    
    func calculateDailyActivity(messages: [Message]) -> [Date: Int] {
        var activity: [Date: Int] = [:]
        let calendar = Calendar.current
        
        for message in messages {
            let day = calendar.startOfDay(for: message.timestamp)
            activity[day, default: 0] += 1
        }
        return activity
    }
    
    func calculateMonthlyActivity(messages: [Message]) -> [String: Int] {
        var activity: [String: Int] = [:]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM"
        
        for message in messages {
            let monthKey = formatter.string(from: message.timestamp)
            activity[monthKey, default: 0] += 1
        }
        return activity
    }
    
    func calculateWordCount(messages: [Message]) -> Int {
        return messages.reduce(0) { total, message in
            let words = message.content.components(separatedBy: .whitespacesAndNewlines)
                .filter { !$0.isEmpty && !$0.isAllEmoji }
            return total + words.count
        }
    }
    
    func calculateMessageTypeCounts(messages: [Message]) -> (emoji: Int, media: Int, deleted: Int, system: Int) {
        var emojiCount = 0
        var mediaCount = 0
        var deletedCount = 0
        var systemCount = 0
        
        for message in messages {
            switch message.messageType {
            case .media:
                mediaCount += 1
            case .deleted:
                deletedCount += 1
            case .system:
                systemCount += 1
            case .text:
                emojiCount += countEmojis(in: message.content)
            }
        }
        
        return (emojiCount: emojiCount, mediaCount: mediaCount, deletedCount: deletedCount, systemCount: systemCount)
    }
    
    private func countEmojis(in text: String) -> Int {
        let emojiRegex = try? NSRegularExpression(pattern: "[\\p{Emoji}\\p{Emoji_Component}]", options: [])
        let range = NSRange(location: 0, length: text.utf16.count)
        return emojiRegex?.numberOfMatches(in: text, options: [], range: range) ?? 0
    }
    
    func getMostActiveHours(from messages: [Message], top: Int = 5) -> [(hour: Int, count: Int)] {
        let activity = calculateHourlyActivity(messages: messages)
        return activity.sorted { $0.value > $1.value }.prefix(top).map { (hour: $0.key, count: $0.value) }
    }
    
    func getMostActiveDays(from messages: [Message], top: Int = 10) -> [(date: Date, count: Int)] {
        let activity = calculateDailyActivity(messages: messages)
        return activity.sorted { $0.value > $1.value }.prefix(top).map { (date: $0.key, count: $0.value) }
    }
    
    func getParticipantPercentageBreakdown(messages: [Message]) -> [(participant: String, count: Int, percentage: Double)] {
        let counts = calculateMessagesByParticipant(messages: messages)
        let total = Double(messages.count)
        
        return counts.sorted { $0.value > $1.value }.map { participant, count in
            let percentage = (Double(count) / total) * 100
            return (participant: participant, count: count, percentage: percentage)
        }
    }
}

private extension String {
    var isAllEmoji: Bool {
        let stripped = self.unicodeScalars.filter { !$0.properties.isEmojiPresentation }
        return stripped.isEmpty
    }
}