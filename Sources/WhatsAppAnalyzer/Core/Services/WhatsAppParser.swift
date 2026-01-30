import Foundation

// MARK: - Parsed Message Type

struct ParsedChatMessage: Sendable {
    let timestamp: Date
    let sender: String
    let content: String
}

final class WhatsAppParser: Sendable {
    
    enum ParseError: Error, LocalizedError {
        case invalidDateFormat(String)
        case malformedLine(String)
        
        var errorDescription: String? {
            switch self {
            case .invalidDateFormat(let date):
                return "Invalid date format: \(date)"
            case .malformedLine(let line):
                return "Malformed line: \(line)"
            }
        }
    }
    
    func parse(from content: String) -> [ParsedChatMessage] {
        var messages: [ParsedChatMessage] = []
        
        // Remove UTF-8 BOM if present
        var cleanContent = content
        if content.hasPrefix("\u{FEFF}") {
            cleanContent = String(content.dropFirst())
        }
        
        // Normalize line endings and split
        let normalizedContent = cleanContent.replacingOccurrences(of: "\r\n", with: "\n")
                                             .replacingOccurrences(of: "\r", with: "\n")
        let lines = normalizedContent.components(separatedBy: "\n")
        
        var currentMessage: (timestamp: Date, sender: String, content: [String])?
        
        // Multiple date formatters to handle different WhatsApp export formats
        let dateFormatters: [DateFormatter] = [
            // European 24h format: [DD/MM/YY, HH:mm:ss]
            {
                let df = DateFormatter()
                df.dateFormat = "[dd/MM/yy, HH:mm:ss]"
                return df
            }(),
            // US 24h format: [MM/DD/YY, HH:mm:ss]
            {
                let df = DateFormatter()
                df.dateFormat = "[MM/dd/yy, HH:mm:ss]"
                return df
            }(),
            // US AM/PM format with single digit: [M/D/YY, H:mm:ss AM/PM]
            {
                let df = DateFormatter()
                df.dateFormat = "[M/d/yy, h:mm:ss a]"
                return df
            }(),
            // European AM/PM format: [DD/MM/YY, HH:mm:ss AM/PM]
            {
                let df = DateFormatter()
                df.dateFormat = "[dd/MM/yy, HH:mm:ss a]"
                return df
            }(),
            // Full year format: [MM/DD/YYYY, HH:mm:ss]
            {
                let df = DateFormatter()
                df.dateFormat = "[MM/dd/yyyy, HH:mm:ss]"
                return df
            }()
        ]
        
        func parseDate(from line: String) -> (date: Date, dateEndIndex: String.Index)? {
            // Find the closing bracket
            guard let bracketEnd = line.firstIndex(of: "]") else { return nil }
            
            // Extract date portion including the brackets
            let dateString = String(line[line.startIndex...bracketEnd])
            
            // Clean up the date string - replace narrow no-break space with regular space
            let cleanedDateString = dateString
                .replacingOccurrences(of: "\u{202F}", with: " ") // Narrow no-break space
                .replacingOccurrences(of: "\u{00A0}", with: " ") // Non-breaking space
            
            for formatter in dateFormatters {
                if let date = formatter.date(from: cleanedDateString) {
                    return (date: date, dateEndIndex: bracketEnd)
                }
            }
            
            return nil
        }
        
        func extractSenderAndContent(from line: String, dateEndIndex: String.Index) -> (sender: String, content: String)? {
            // Find the colon that separates sender from content
            guard let colonIndex = line[dateEndIndex...].firstIndex(of: ":") else { return nil }
            
            // Sender is between the closing bracket and the colon
            let senderStart = line.index(dateEndIndex, offsetBy: 2) // Skip "] "
            guard colonIndex > senderStart else { return nil }
            
            let sender = String(line[senderStart..<colonIndex]).trimmingCharacters(in: .whitespaces)
            
            // Content is after the colon
            let contentStart = line.index(colonIndex, offsetBy: 1)
            guard contentStart < line.endIndex else {
                return (sender: sender, content: "")
            }
            
            let content = String(line[contentStart...]).trimmingCharacters(in: .whitespaces)
            
            return (sender: sender, content: content)
        }
        
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if trimmedLine.isEmpty { continue }
            
            // Check if line starts with [ (after removing any RTL/LTR marks) which indicates a new message
            let cleanedLineStart = trimmedLine.replacingOccurrences(of: "\u{200E}", with: "") // Remove LTR mark
                                           .replacingOccurrences(of: "\u{200F}", with: "") // Remove RTL mark
            if cleanedLineStart.hasPrefix("[") {
                // Save previous message if exists
                if let existingMessage = currentMessage {
                    let message = ParsedChatMessage(
                        timestamp: existingMessage.timestamp,
                        sender: existingMessage.sender,
                        content: existingMessage.content.joined(separator: "\n")
                    )
                    messages.append(message)
                }
                
                // Parse the new message using cleaned line (without RTL/LTR marks)
                guard let dateResult = parseDate(from: cleanedLineStart) else {
                    // This might be a line that starts with [ but isn't a date
                    // Append to current message if exists
                    if currentMessage != nil {
                        currentMessage?.content.append(trimmedLine)
                    }
                    continue
                }
                
                if let (sender, content) = extractSenderAndContent(from: cleanedLineStart, dateEndIndex: dateResult.dateEndIndex) {
                    currentMessage = (timestamp: dateResult.date, sender: sender, content: [content])
                } else {
                    currentMessage = nil
                }
            } else {
                // Continue previous message
                currentMessage?.content.append(trimmedLine)
            }
        }
        
        // Don't forget the last message
        if let existingMessage = currentMessage {
            let message = ParsedChatMessage(
                timestamp: existingMessage.timestamp,
                sender: existingMessage.sender,
                content: existingMessage.content.joined(separator: "\n")
            )
            messages.append(message)
        }
        
        return messages
    }
    
    func parseConversations(from content: String, title: String) -> Conversation? {
        let parsedMessages = parse(from: content)
        guard !parsedMessages.isEmpty else { return nil }
        
        let conversation = Conversation(title: title)
        var participants: [String: Participant] = [:]
        
        for parsedMessage in parsedMessages {
            let message = Message(
                timestamp: parsedMessage.timestamp,
                sender: parsedMessage.sender,
                content: parsedMessage.content
            )
            message.conversation = conversation
            conversation.messages.append(message)
            
            if !parsedMessage.sender.isEmpty {
                if participants[parsedMessage.sender] == nil {
                    let participant = Participant(name: parsedMessage.sender)
                    participant.messageCount = 1
                    participants[parsedMessage.sender] = participant
                    conversation.participants.append(participant)
                } else {
                    participants[parsedMessage.sender]?.messageCount += 1
                }
            }
        }
        
        return conversation
    }
}
