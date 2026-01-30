import Foundation
import SwiftData

@Model
final class Conversation {
    var timestamp: Date
    var title: String
    var importDate: Date
    
    @Relationship(deleteRule: .cascade, inverse: \Message.conversation)
    var messages: [Message] = []
    
    @Relationship(deleteRule: .nullify, inverse: \Participant.conversations)
    var participants: [Participant] = []
    
    init(title: String, importDate: Date = Date()) {
        self.title = title
        self.importDate = importDate
        self.timestamp = Date()
    }
}