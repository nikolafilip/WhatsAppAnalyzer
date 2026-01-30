import Foundation
import SwiftData

@Model
final class Conversation {
    var timestamp: Date
    var title: String
    var importDate: Date
    var mediaFolderPath: String?
    
    @Relationship(deleteRule: .cascade, inverse: \Message.conversation)
    var messages: [Message] = []
    
    @Relationship(deleteRule: .nullify)
    var participants: [Participant] = []
    
    init(title: String, importDate: Date = Date(), mediaFolderPath: String? = nil) {
        self.title = title
        self.importDate = importDate
        self.timestamp = Date()
        self.mediaFolderPath = mediaFolderPath
    }
}