import Foundation

class WhatsAppParser {
    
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
    
    func parse(from content: String) -> [Message] {
        var messages: [Message] = []
        let lines = content.components(separatedBy: .newlines)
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
            // European AM/PM format: [DD/MM/YY, H:mm:ss AM/PM]
            {
                let df = DateFormatter()
                df.dateFormat = "[dd/MM/yy, h:mm:ss a]"
                return df
            }(),
            // US AM/PM format: [M/D/YY, H:mm:ss AM/PM]
            {
                let df = DateFormatter()
                df.dateFormat = "[M/d/yy, h:mm:ss a]"
                return df
            }()
        ]
        
        func parseDate(from line: String) -> (date: Date, dateEndIndex: String.Index)? {
            // Try to find the closing bracket
            guard let bracketEnd = line.firstIndex(of: "]") else { return nil }
            let dateString = String(line[line.startIndex...bracketEnd])
            
            for formatter in dateFormatters {
                if let date = formatter.date(from: dateString) {
                    return (date: date, dateEndIndex: bracketEnd)
                }
            }
            return nil
        }
        
        func extractSenderAndContent(from line: String, dateEndIndex: String.Index) -> (sender: String, content: String)? {
            guard let colonIndex = line.firstIndex(of: ":") else { return nil }
            
            // Sender starts after the closing bracket and space
            let senderStart = line.index(dateEndIndex, offsetBy: 2)
            guard colonIndex > senderStart else { return nil }
            
            let sender = String(line[senderStart..<colonIndex]).trimmingCharacters(in: .whitespaces)
            let contentStart = line.index(colonIndex, offsetBy: 2)
            
            guard contentStart < line.endIndex else {
                return (sender: sender, content: "")
            }
            
            let content = String(line[contentStart...])
            
            return (sender: sender, content: content)
        }
        
        for (_, line) in lines.enumerated() {
            let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if trimmedLine.isEmpty { continue }
            
            // Check if line starts with [ which indicates a new message
            if trimmedLine.hasPrefix("[") {
                // Save previous message if exists
                if let existingMessage = currentMessage {
                    let message = Message(
                        timestamp: existingMessage.timestamp,
                        sender: existingMessage.sender,
                        content: existingMessage.content.joined(separator: "\n")
                    )
                    messages.append(message)
                }
                
                // Parse the new message
                guard let dateResult = parseDate(from: trimmedLine) else {
                    // This might be a line that starts with [ but isn't a date
                    // Append to current message if exists
                    if currentMessage != nil {
                        currentMessage?.content.append(trimmedLine)
                    }
                    continue
                }
                
                if let (sender, content) = extractSenderAndContent(from: trimmedLine, dateEndIndex: dateResult.dateEndIndex) {
                    currentMessage = (timestamp: dateResult.date, sender: sender, content: [content])
                } else {
                    currentMessage = nil
                }
            } else {
                // Continue previous message
                currentMessage?.content.append(trimmedLine)
            }
        }
        
        if let existingMessage = currentMessage {
            let message = Message(
                timestamp: existingMessage.timestamp,
                sender: existingMessage.sender,
                content: existingMessage.content.joined(separator: "\n")
            )
            messages.append(message)
        }
        
        return messages
    }
    
    func parseConversations(from content: String, title: String) -> Conversation? {
        let messages = parse(from: content)
        guard !messages.isEmpty else { return nil }
        
        let conversation = Conversation(title: title)
        var participants: [String: Participant] = [:]
        
        for message in messages {
            message.conversation = conversation
            conversation.messages.append(message)
            
            if !message.sender.isEmpty {
                if participants[message.sender] == nil {
                    participants[message.sender] = Participant(name: message.sender)
                    conversation.participants.append(participants[message.sender]!)
                }
                participants[message.sender]?.messageCount += 1
            }
        }
        
        return conversation
    }
}