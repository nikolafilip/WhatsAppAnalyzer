import Foundation
import SwiftData

@Model
final class Participant: @unchecked Sendable {
    var name: String
    var messageCount: Int = 0
    
    init(name: String) {
        self.name = name
    }
}