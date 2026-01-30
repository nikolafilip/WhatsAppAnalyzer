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
        let pdfMetaData = [
            kCGPDFContextCreator: "WhatsApp Analyzer" as CFString,
            kCGPDFContextAuthor: "WhatsApp Analyzer" as CFString,
            kCGPDFContextTitle: conversation.title as CFString
        ] as [CFString: Any]
        
        var pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // Standard US Letter
        
        let mutableData = NSMutableData()
        guard let dataConsumer = CGDataConsumer(data: mutableData as CFMutableData) else {
            throw ExportError.pdfCreationFailed
        }
        
        guard let pdfContext = CGContext(consumer: dataConsumer, mediaBox: &pageRect, pdfMetaData as CFDictionary) else {
            throw ExportError.pdfCreationFailed
        }
        
        // Begin page
        pdfContext.beginPDFPage(nil as CFDictionary?)
        
        // Setup fonts
        let titleFont = NSFont.boldSystemFont(ofSize: 24)
        let bodyFont = NSFont.systemFont(ofSize: 12)
        
        let margin: CGFloat = 50
        var currentY = pageRect.height - margin
        
        // Title
        conversation.title.draw(at: CGPoint(x: margin, y: currentY), withAttributes: [.font: titleFont])
        currentY -= 60
        
        // Export Info
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short
        
        let exportInfo = "Exported on: \(dateFormatter.string(from: Date()))\n"
        let participantsInfo = "Participants: \(conversation.participants.count)\n"
        let messagesInfo = "Total Messages: \(conversation.messages.count)\n"
        
        let infoText = exportInfo + participantsInfo + messagesInfo
        infoText.draw(at: CGPoint(x: margin, y: currentY), withAttributes: [.font: bodyFont])
        currentY -= 80
        
        // Messages
        let sortedMessages = conversation.messages.sorted { $0.timestamp < $1.timestamp }
        
        for message in sortedMessages {
            if currentY < margin + 100 {
                pdfContext.endPDFPage()
                pdfContext.beginPDFPage(nil)
                currentY = pageRect.height - margin
            }
            
            let messageFormatter = DateFormatter()
            messageFormatter.dateStyle = .short
            messageFormatter.timeStyle = .short
            
            let messageText = "[\(messageFormatter.string(from: message.timestamp))] \(message.sender): \(message.content)"
            let attributedString = NSAttributedString(string: messageText, attributes: [.font: bodyFont])
            
            let textStorage = NSTextStorage(attributedString: attributedString)
            let layoutManager = NSLayoutManager()
            let textContainer = NSTextContainer(size: CGSize(width: pageRect.width - 2 * margin, height: CGFloat.greatestFiniteMagnitude))
            
            layoutManager.addTextContainer(textContainer)
            textStorage.addLayoutManager(layoutManager)
            
            let usedRect = layoutManager.usedRect(for: textContainer)
            let textHeight = usedRect.height
            
            let drawingPoint = CGPoint(x: margin, y: currentY - textHeight)
            layoutManager.drawBackground(forGlyphRange: NSRange(location: 0, length: attributedString.length), at: drawingPoint)
            layoutManager.drawGlyphs(forGlyphRange: NSRange(location: 0, length: attributedString.length), at: drawingPoint)
            
            currentY -= textHeight + 20
        }
        
        pdfContext.endPDFPage()
        pdfContext.closePDF()
        
        return mutableData as Data
    }
    
    func exportAnalyticsToPDF(_ analytics: AnalyticsData, conversation: Conversation) throws -> Data {
        let pdfMetaData = [
            kCGPDFContextCreator: "WhatsApp Analyzer" as CFString,
            kCGPDFContextAuthor: "WhatsApp Analyzer" as CFString,
            kCGPDFContextTitle: "\(conversation.title) - Analytics" as CFString
        ] as [CFString: Any]
        
        var pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
        
        let mutableData = NSMutableData()
        guard let dataConsumer = CGDataConsumer(data: mutableData as CFMutableData) else {
            throw ExportError.pdfCreationFailed
        }
        
        guard let pdfContext = CGContext(consumer: dataConsumer, mediaBox: &pageRect, pdfMetaData as CFDictionary) else {
            throw ExportError.pdfCreationFailed
        }
        
        pdfContext.beginPDFPage(nil as CFDictionary?)
        
        let titleFont = NSFont.boldSystemFont(ofSize: 24)
        let headerFont = NSFont.boldSystemFont(ofSize: 18)
        let bodyFont = NSFont.systemFont(ofSize: 12)
        
        let margin: CGFloat = 50
        var currentY = pageRect.height - margin
        
        // Title
        "\(conversation.title) - Analytics Report".draw(at: CGPoint(x: margin, y: currentY), withAttributes: [.font: titleFont])
        currentY -= 60
        
        // Export Info
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short
        
        let exportInfo = "Exported on: \(dateFormatter.string(from: Date()))"
        exportInfo.draw(at: CGPoint(x: margin, y: currentY), withAttributes: [.font: bodyFont])
        currentY -= 60
        
        // Overview Section
        currentY = drawPDFSectionHeader(title: "Overview", at: currentY, margin: margin, font: headerFont)
        
        let conversationFormatter = DateFormatter()
        conversationFormatter.dateStyle = .medium
        
        let dateRangeText: String
        if let dateRange = analytics.dateRange {
            dateRangeText = "\(conversationFormatter.string(from: dateRange.start)) to \(conversationFormatter.string(from: dateRange.end))"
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
        
        currentY = drawPDFText(overviewText, at: currentY, margin: margin, font: bodyFont, maxWidth: pageRect.width - 2 * margin)
        currentY -= 20
        
        // Participants Section
        if currentY < margin + 200 {
            pdfContext.endPDFPage()
            pdfContext.beginPDFPage(nil as CFDictionary?)
            currentY = pageRect.height - margin
        }
        
        currentY = drawPDFSectionHeader(title: "Participant Statistics", at: currentY, margin: margin, font: headerFont)
        
        let sortedParticipants = analytics.messagesByParticipant.sorted { $0.value > $1.value }
        for (participantName, messageCount) in sortedParticipants {
            if currentY < margin + 100 {
                pdfContext.endPDFPage()
                pdfContext.beginPDFPage(nil as CFDictionary?)
                currentY = pageRect.height - margin
            }
            
            let percentage = Int((Double(messageCount) / Double(analytics.totalMessages)) * 100)
            let participantText = "\(participantName)\nMessages: \(messageCount) (\(percentage)%)"
            
            currentY = drawPDFText(participantText, at: currentY, margin: margin, font: bodyFont, maxWidth: pageRect.width - 2 * margin)
            currentY -= 10
        }
        
        // Activity Section
        if currentY < margin + 300 {
            pdfContext.endPDFPage()
            pdfContext.beginPDFPage(nil as CFDictionary?)
            currentY = pageRect.height - margin
        }
        
        currentY = drawPDFSectionHeader(title: "Activity Patterns", at: currentY, margin: margin, font: headerFont)
        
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
        
        currentY = drawPDFText(activityText, at: currentY, margin: margin, font: bodyFont, maxWidth: pageRect.width - 2 * margin)
        
        pdfContext.endPDFPage()
        pdfContext.closePDF()
        
        return mutableData as Data
    }
    
    // MARK: - Helper Methods
    
    private func drawPDFSectionHeader(title: String, at y: CGFloat, margin: CGFloat, font: NSFont) -> CGFloat {
        title.draw(at: CGPoint(x: margin, y: y), withAttributes: [.font: font])
        return y - 40
    }
    
    private func drawPDFText(_ text: String, at y: CGFloat, margin: CGFloat, font: NSFont, maxWidth: CGFloat) -> CGFloat {
        let attributedString = NSAttributedString(string: text, attributes: [.font: font])
        
        let textStorage = NSTextStorage(attributedString: attributedString)
        let layoutManager = NSLayoutManager()
        let textContainer = NSTextContainer(size: CGSize(width: maxWidth, height: CGFloat.greatestFiniteMagnitude))
        
        layoutManager.addTextContainer(textContainer)
        textStorage.addLayoutManager(layoutManager)
        
        let usedRect = layoutManager.usedRect(for: textContainer)
        let textHeight = usedRect.height
        
        let drawingPoint = CGPoint(x: margin, y: y - textHeight)
        layoutManager.drawBackground(forGlyphRange: NSRange(location: 0, length: attributedString.length), at: drawingPoint)
        layoutManager.drawGlyphs(forGlyphRange: NSRange(location: 0, length: attributedString.length), at: drawingPoint)
        
        return y - textHeight - 10
    }
}

// MARK: - Export Error

enum ExportError: Error {
    case pdfCreationFailed
    case userCancelled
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
        case hourlyActivity, monthlyActivity
        case wordCount, emojiCount, mediaCount, deletedCount, systemCount
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(totalMessages, forKey: .totalMessages)
        try container.encode(messagesByParticipant, forKey: .messagesByParticipant)
        try container.encode(dateRange.map { DateRange(start: $0.start, end: $0.end) }, forKey: .dateRange)
        try container.encode(hourlyActivity, forKey: .hourlyActivity)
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
        monthlyActivity = try container.decode([String: Int].self, forKey: .monthlyActivity)
        wordCount = try container.decode(Int.self, forKey: .wordCount)
        emojiCount = try container.decode(Int.self, forKey: .emojiCount)
        mediaCount = try container.decode(Int.self, forKey: .mediaCount)
        deletedCount = try container.decode(Int.self, forKey: .deletedCount)
        systemCount = try container.decode(Int.self, forKey: .systemCount)
        
        dailyActivity = [:]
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
