import Foundation
import SwiftData

enum MessageType: String, CaseIterable, Codable, Sendable {
    case text = "text"
    case media = "media"
    case system = "system"
    case deleted = "deleted"
}

@Model
final class Message: @unchecked Sendable {
    var timestamp: Date
    var sender: String
    var content: String
    var messageType: MessageType
    
    @Relationship
    var conversation: Conversation?
    
    init(timestamp: Date, sender: String, content: String, messageType: MessageType = .text, conversation: Conversation? = nil) {
        self.timestamp = timestamp
        self.sender = sender
        self.content = content
        self.messageType = messageType
        self.conversation = conversation
    }
}