import Foundation
import SwiftData

@Model
final class Conversation: @unchecked Sendable {
    var timestamp: Date
    var title: String
    var importDate: Date
    
    @Relationship(deleteRule: .cascade, inverse: \Message.conversation)
    var messages: [Message] = []
    
    init(title: String, importDate: Date = Date()) {
        self.title = title
        self.importDate = importDate
        self.timestamp = Date()
    }
}