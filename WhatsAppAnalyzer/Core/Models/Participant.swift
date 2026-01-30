import Foundation
import SwiftData

@Model
final class Participant {
    var name: String
    var messageCount: Int = 0
    
    @Relationship(inverse: \Conversation.participants)
    var conversations: [Conversation] = []
    
    init(name: String) {
        self.name = name
    }
}