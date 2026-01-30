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
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "[dd/MM/yy, HH:mm:ss]"
        
        let altDateFormatter = DateFormatter()
        altDateFormatter.dateFormat = "[MM/dd/yy, HH:mm:ss]"
        
        func parseDate(from line: String) -> Date? {
            if line.count >= 20 {
                let dateRange = line[line.startIndex..<line.index(line.startIndex, offsetBy: 20)]
                if let date = dateFormatter.date(from: String(dateRange)) {
                    return date
                }
                if let date = altDateFormatter.date(from: String(dateRange)) {
                    return date
                }
            }
            return nil
        }
        
        func extractSenderAndContent(from line: String) -> (sender: String, content: String)? {
            guard let colonIndex = line.firstIndex(of: ":") else { return nil }
            let senderStart = line.index(line.startIndex, offsetBy: 21)
            guard colonIndex > senderStart else { return nil }
            
            let sender = String(line[senderStart..<colonIndex]).trimmingCharacters(in: .whitespaces)
            let contentStart = line.index(colonIndex, offsetBy: 2)
            let content = String(line[contentStart...])
            
            return (sender: sender, content: content)
        }
        
        for (_, line) in lines.enumerated() {
            let trimmedLine = line.trimmingCharacters(in: .whitespaces)
            
            if trimmedLine.isEmpty { continue }
            
            if trimmedLine.hasPrefix("[") {
                if let existingMessage = currentMessage {
                    let message = Message(
                        timestamp: existingMessage.timestamp,
                        sender: existingMessage.sender,
                        content: existingMessage.content.joined(separator: "\n")
                    )
                    messages.append(message)
                }
                
                guard let timestamp = parseDate(from: trimmedLine) else {
                    continue
                }
                
                if let (sender, content) = extractSenderAndContent(from: trimmedLine) {
                    currentMessage = (timestamp: timestamp, sender: sender, content: [content])
                } else {
                    currentMessage = nil
                }
            } else {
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
                    participants[message.sender]?.conversations.append(conversation)
                    conversation.participants.append(participants[message.sender]!)
                }
                participants[message.sender]?.messageCount += 1
            }
        }
        
        return conversation
    }
}