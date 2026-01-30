import Foundation
import PDFKit

class ExportService {
    
    // MARK: - JSON Export
    
    func exportConversationToJSON(_ conversation: Conversation) throws -> Data {
        let exportData = ConversationExportData(
            title: conversation.title,
            importDate: conversation.importDate,
            participants: conversation.participants.map { ParticipantExportData(name: $0.name, messageCount: $0.messageCount) },
            messages: conversation.messages.sorted { $0.timestamp < $1.timestamp }.map { MessageExportData(from: $0) }
        )
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        
        return try encoder.encode(exportData)
    }
    
    func exportAnalyticsToJSON(_ analytics: AnalyticsData) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        
        return try encoder.encode(analytics)
    }
    
    // MARK: - PDF Export
    
    func exportConversationToPDF(_ conversation: Conversation) throws -> Data {
        let pdfMetaData = [kCGPDFContextCreator: "WhatsApp Analyzer",
                          kCGPDFContextAuthor: "WhatsApp Analyzer",
                          kCGPDFContextTitle: conversation.title]
        
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // Standard US Letter
        let pdfData = NSMutableData()
        
        UIGraphicsBeginPDFContextToData(pdfData, pageRect, pdfMetaData)
        UIGraphicsBeginPDFPage()
        
        let context = UIGraphicsGetCurrentContext()
        let titleFont = UIFont.boldSystemFont(ofSize: 24)
        let headerFont = UIFont.boldSystemFont(ofSize: 16)
        let bodyFont = UIFont.systemFont(ofSize: 12)
        let margin: CGFloat = 50
        let yPosition: CGFloat = 50
        
        // Title
        let titleRect = CGRect(x: margin, y: yPosition, width: pageRect.width - 2 * margin, height: 50)
        conversation.title.draw(in: titleRect, withAttributes: [.font: titleFont])
        
        // Export Info
        var currentY = yPosition + 80
        let exportInfo = "Exported on: \(DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short))\n"
        let participantsInfo = "Participants: \(conversation.participants.count)\n"
        let messagesInfo = "Total Messages: \(conversation.messages.count)\n"
        
        let infoText = exportInfo + participantsInfo + messagesInfo
        let infoRect = CGRect(x: margin, y: currentY, width: pageRect.width - 2 * margin, height: 60)
        infoText.draw(in: infoRect, withAttributes: [.font: bodyFont])
        
        // Messages
        currentY += 100
        let sortedMessages = conversation.messages.sorted { $0.timestamp < $1.timestamp }
        
        for message in sortedMessages {
            guard currentY < pageRect.height - 100 else {
                UIGraphicsBeginPDFPage()
                currentY = 50
            }
            
            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .short
            dateFormatter.timeStyle = .short
            
            let messageText = "[\(dateFormatter.string(from: message.timestamp))] \(message.sender): \(message.content)\n\n"
            let messageRect = CGRect(x: margin, y: currentY, width: pageRect.width - 2 * margin, height: 40)
            
            messageText.draw(in: messageRect, withAttributes: [.font: bodyFont])
            currentY += 40
        }
        
        UIGraphicsEndPDFContext()
        return pdfData as Data
    }
    
    func exportAnalyticsToPDF(_ analytics: AnalyticsData, conversation: Conversation) throws -> Data {
        let pdfMetaData = [kCGPDFContextCreator: "WhatsApp Analyzer",
                          kCGPDFContextAuthor: "WhatsApp Analyzer",
                          kCGPDFContextTitle: "\(conversation.title) - Analytics"]
        
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
        let pdfData = NSMutableData()
        
        UIGraphicsBeginPDFContextToData(pdfData, pageRect, pdfMetaData)
        UIGraphicsBeginPDFPage()
        
        let titleFont = UIFont.boldSystemFont(ofSize: 24)
        let headerFont = UIFont.boldSystemFont(ofSize: 18)
        let bodyFont = UIFont.systemFont(ofSize: 12)
        let margin: CGFloat = 50
        var currentY: CGFloat = 50
        
        // Title
        let titleRect = CGRect(x: margin, y: currentY, width: pageRect.width - 2 * margin, height: 50)
        ("\(conversation.title) - Analytics Report").draw(in: titleRect, withAttributes: [.font: titleFont])
        
        currentY += 80
        
        // Export Info
        let exportInfo = "Exported on: \(DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short))"
        let infoRect = CGRect(x: margin, y: currentY, width: pageRect.width - 2 * margin, height: 30)
        exportInfo.draw(in: infoRect, withAttributes: [.font: bodyFont])
        
        currentY += 60
        
        // Overview Section
        drawPDFSectionHeader(title: "Overview", at: &currentY, in: pageRect, font: headerFont, margin: margin)
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        
        let dateRangeText: String
        if let dateRange = analytics.dateRange {
            dateRangeText = "\(dateFormatter.string(from: dateRange.start)) to \(dateFormatter.string(from: dateRange.end))"
        } else {
            dateRangeText = "N/A"
        }
        
        let daysInConversation = analytics.dateRange.map { Calendar.current.dateComponents([.day], from: $0.start, to: $0.end).day ?? 1 } ?? 1
        let averageMessagesPerDay = Double(analytics.totalMessages) / Double(daysInConversation)
        
        let overviewText = """
        Total Messages: \(analytics.totalMessages)
        Total Participants: \(analytics.messagesByParticipant.count)
        Date Range: \(dateRangeText)
        Average Messages per Day: \(String(format: "%.1f", averageMessagesPerDay))
        """
        
        currentY += drawPDFText(overviewText, at: currentY, in: pageRect, font: bodyFont, margin: margin)
        
        // Participants Section
        currentY += 40
        drawPDFSectionHeader(title: "Participant Statistics", at: &currentY, in: pageRect, font: headerFont, margin: margin)
        
        let sortedParticipants = analytics.messagesByParticipant.sorted { $0.value > $1.value }
        for (participantName, messageCount) in sortedParticipants {
            guard currentY < pageRect.height - 100 else {
                UIGraphicsBeginPDFPage()
                currentY = 50
            }
            
            let percentage = Int((Double(messageCount) / Double(analytics.totalMessages)) * 100)
            let participantText = """
            \(participantName)
            Messages: \(messageCount) (\(percentage)%)
            
            """
            
            currentY += drawPDFText(participantText, at: currentY, in: pageRect, font: bodyFont, margin: margin)
        }
        
        // Activity Section
        currentY += 40
        drawPDFSectionHeader(title: "Activity Patterns", at: &currentY, in: pageRect, font: headerFont, margin: margin)
        
        let mostActiveHour = analytics.hourlyActivity.max { $0.value < $1.value }?.key ?? 0
        let mostActiveDay = analytics.dailyActivity.max { $0.value < $1.value }
        
        let dayFormatter = DateFormatter()
        dayFormatter.dateStyle = .medium
        
        let mostActiveDayText = mostActiveDay.map { dayFormatter.string(from: $0.key) } ?? "N/A"
        
        let averageMessageLength = analytics.totalMessages > 0 ? Double(analytics.wordCount) / Double(analytics.totalMessages) : 0
        
        let activityText = """
        Most Active Hour: \(mostActiveHour):00
        Most Active Day: \(mostActiveDayText)
        Average Word Count per Message: \(String(format: "%.1f", averageMessageLength))
        Total Words: \(analytics.wordCount)
        Total Emojis: \(analytics.emojiCount)
        Media Messages: \(analytics.mediaCount)
        Deleted Messages: \(analytics.deletedCount)
        System Messages: \(analytics.systemCount)
        """
        
        currentY += drawPDFText(activityText, at: currentY, in: pageRect, font: bodyFont, margin: margin)
        
        UIGraphicsEndPDFContext()
        return pdfData as Data
    }
    
    // MARK: - Helper Methods
    
    private func drawPDFSectionHeader(title: String, at yPosition: inout CGFloat, in pageRect: CGRect, font: UIFont, margin: CGFloat) {
        let titleRect = CGRect(x: margin, y: yPosition, width: pageRect.width - 2 * margin, height: 40)
        title.draw(in: titleRect, withAttributes: [.font: font])
        yPosition += 50
    }
    
    private func drawPDFText(_ text: String, at yPosition: CGFloat, in pageRect: CGRect, font: UIFont, margin: CGFloat) -> CGFloat {
        let textRect = CGRect(x: margin, y: yPosition, width: pageRect.width - 2 * margin, height: 200)
        text.draw(in: textRect, withAttributes: [.font: font])
        
        let textSize = text.size(withAttributes: [.font: font])
        let lineHeight = textSize.height / ceil(textSize.width / (pageRect.width - 2 * margin))
        return min(lineHeight + 20, 80) // Return actual height used
    }
}

// MARK: - Export Data Structures

struct ConversationExportData: Codable {
    let title: String
    let importDate: Date
    let participants: [ParticipantExportData]
    let messages: [MessageExportData]
}

struct ParticipantExportData: Codable {
    let name: String
    let messageCount: Int
}

struct MessageExportData: Codable {
    let timestamp: Date
    let sender: String
    let content: String
    let messageType: String
    
    init(from message: Message) {
        self.timestamp = message.timestamp
        self.sender = message.sender
        self.content = message.content
        self.messageType = message.messageType.rawValue
    }
}

extension AnalyticsData: Codable {
    enum CodingKeys: String, CodingKey {
        case totalMessages, messagesByParticipant, dateRange
        case hourlyActivity, dailyActivity, monthlyActivity
        case wordCount, emojiCount, mediaCount, deletedCount, systemCount
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(totalMessages, forKey: .totalMessages)
        try container.encode(messagesByParticipant, forKey: .messagesByParticipant)
        try container.encode(dateRange.map { DateRange(start: $0.start, end: $0.end) }, forKey: .dateRange)
        try container.encode(hourlyActivity, forKey: .hourlyActivity)
        try container.encode(dailyActivity.mapValues { DateFormatter.localizedString(from: $0, dateStyle: .short, timeStyle: .none) }, forKey: .dailyActivity)
        try container.encode(monthlyActivity, forKey: .monthlyActivity)
        try container.encode(wordCount, forKey: .wordCount)
        try container.encode(emojiCount, forKey: .emojiCount)
        try container.encode(mediaCount, forKey: .mediaCount)
        try container.encode(deletedCount, forKey: .deletedCount)
        try container.encode(systemCount, forKey: .systemCount)
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        totalMessages = try container.decode(Int.self, forKey: .totalMessages)
        messagesByParticipant = try container.decode([String: Int].self, forKey: .messagesByParticipant)
        
        if let dateRangeData = try container.decodeIfPresent(DateRange.self, forKey: .dateRange) {
            dateRange = (start: dateRangeData.start, end: dateRangeData.end)
        } else {
            dateRange = nil
        }
        
        hourlyActivity = try container.decode([Int: Int].self, forKey: .hourlyActivity)
        
        let dailyActivityStrings = try container.decodeIfPresent([String: String].self, forKey: .dailyActivity) ?? [:]
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        dailyActivity = try dailyActivityStrings.mapValues { dateString in
            guard let date = formatter.date(from: dateString) else {
                throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Invalid date format"))
            }
            return date
        }
        
        monthlyActivity = try container.decode([String: Int].self, forKey: .monthlyActivity)
        wordCount = try container.decode(Int.self, forKey: .wordCount)
        emojiCount = try container.decode(Int.self, forKey: .emojiCount)
        mediaCount = try container.decode(Int.self, forKey: .mediaCount)
        deletedCount = try container.decode(Int.self, forKey: .deletedCount)
        systemCount = try container.decode(Int.self, forKey: .systemCount)
    }
}

struct DateRange: Codable {
    let start: Date
    let end: Date
}

struct ParticipantAnalytics: Codable {
    let name: String
    let messageCount: Int
    let percentageOfTotal: Int
    let firstMessageDate: String?
    let lastMessageDate: String?
}