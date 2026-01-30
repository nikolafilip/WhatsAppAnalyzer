import Foundation
import SwiftData

// MARK: - Parsed Data Types

struct ParsedMessage: Sendable {
    let timestamp: Date
    let sender: String
    let content: String
    let messageType: MessageType
}

struct ParsedConversationData: Sendable {
    let title: String
    let messages: [ParsedMessage]
    let participants: [String: Int]  // name -> message count
    let mediaFolderPath: String?
}

// MARK: - Import Service

@MainActor
class ImportService {
    private let parser = WhatsAppParser()
    private var progressHandler: ((String, Double) -> Void)?
    
    enum ImportError: Error, LocalizedError {
        case unsupportedFileType(String)
        case fileReadError(String)
        case zipExtractionError(String)
        case parseError(String)
        
        var errorDescription: String? {
            switch self {
            case .unsupportedFileType(let ext):
                return "Unsupported file type: \(ext)"
            case .fileReadError(let message):
                return "Failed to read file: \(message)"
            case .zipExtractionError(let message):
                return "Failed to extract ZIP: \(message)"
            case .parseError(let message):
                return "Failed to parse content: \(message)"
            }
        }
    }
    
    func setProgressHandler(_ handler: @escaping (String, Double) -> Void) {
        progressHandler = handler
    }
    
    func reportProgress(message: String, percentage: Double) {
        progressHandler?(message, percentage)
    }
    
    func importFile(from url: URL) async throws -> ParsedConversationData {
        let fileExtension = url.pathExtension.lowercased()
        
        switch fileExtension {
        case "txt":
            return try await importTXTFile(from: url)
        case "zip":
            return try await importZIPFile(from: url)
        default:
            throw ImportError.unsupportedFileType(fileExtension)
        }
    }
    
    private func importTXTFile(from url: URL) async throws -> ParsedConversationData {
        let fileName = url.deletingPathExtension().lastPathComponent
        
        reportProgress(message: "Reading file...", percentage: 0.1)
        
        // Perform file I/O and parsing on background thread
        let parsedData = try await Task.detached(priority: .userInitiated) { () -> ParsedConversationData in
            do {
                let content = try String(contentsOf: url, encoding: .utf8)
                
                let parser = WhatsAppParser()
                let messages = parser.parse(from: content)
                
                guard !messages.isEmpty else {
                    throw ImportError.parseError("No valid messages found in file")
                }
                
                // Count messages per participant
                var participantCounts: [String: Int] = [:]
                for message in messages {
                    if !message.sender.isEmpty {
                        participantCounts[message.sender, default: 0] += 1
                    }
                }
                
                // Convert to serializable format with proper media detection
                let messageData = messages.map { msg -> ParsedMessage in
                    let type = ImportService.detectMessageType(content: msg.content, sender: msg.sender)
                    return ParsedMessage(
                        timestamp: msg.timestamp,
                        sender: msg.sender,
                        content: msg.content,
                        messageType: type
                    )
                }
                
                return ParsedConversationData(
                    title: fileName,
                    messages: messageData,
                    participants: participantCounts,
                    mediaFolderPath: nil
                )
            } catch {
                if error is ImportError {
                    throw error
                }
                throw ImportError.fileReadError(error.localizedDescription)
            }
        }.value
        
        reportProgress(message: "Processing \(parsedData.messages.count) messages...", percentage: 0.6)
        
        return parsedData
    }
    
    private func importZIPFile(from url: URL) async throws -> ParsedConversationData {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        
        do {
            reportProgress(message: "Extracting ZIP...", percentage: 0.1)
            
            try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
            
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
            task.arguments = ["-q", url.path, "-d", tempDir.path]
            
            do {
                try task.run()
                task.waitUntilExit()
            } catch {
                throw ImportError.zipExtractionError("Failed to run unzip: \(error.localizedDescription)")
            }
            
            guard task.terminationStatus == 0 else {
                throw ImportError.zipExtractionError("Unzip failed with status \(task.terminationStatus)")
            }
            
            reportProgress(message: "Finding chat file...", percentage: 0.3)
            
            let allFiles = try FileManager.default.contentsOfDirectory(
                at: tempDir,
                includingPropertiesForKeys: nil
            )
            
            // Look for .txt files (including hidden ones like _chat.txt)
            let txtFiles = allFiles.filter { 
                $0.pathExtension.lowercased() == "txt" || $0.lastPathComponent.hasSuffix(".txt")
            }
            
            guard !txtFiles.isEmpty else {
                throw ImportError.zipExtractionError("No TXT files found in ZIP")
            }
            
            guard txtFiles.count == 1 else {
                throw ImportError.zipExtractionError("Multiple TXT files found. Expected exactly one.")
            }
            
            // Find media files
            let mediaFiles = allFiles.filter { file in
                let ext = file.pathExtension.lowercased()
                return ["jpg", "jpeg", "png", "gif", "webp", "mp4", "mov"].contains(ext)
            }
            
            reportProgress(message: "Found \(mediaFiles.count) media files...", percentage: 0.4)
            
            // Copy media files to persistent storage
            var mediaFolderPath: String? = nil
            if !mediaFiles.isEmpty {
                let documentsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
                let mediaDir = documentsDir.appendingPathComponent("WhatsAppAnalyzer/Media").appendingPathComponent(UUID().uuidString)
                try FileManager.default.createDirectory(at: mediaDir, withIntermediateDirectories: true)
                
                for file in mediaFiles {
                    let destination = mediaDir.appendingPathComponent(file.lastPathComponent)
                    try FileManager.default.copyItem(at: file, to: destination)
                }
                mediaFolderPath = mediaDir.path
                reportProgress(message: "Copied \(mediaFiles.count) media files...", percentage: 0.5)
            }
            
            let txtFile = txtFiles.first!
            let parsedData = try await importTXTFile(from: txtFile)
            
            // Return with media folder path
            return ParsedConversationData(
                title: parsedData.title,
                messages: parsedData.messages,
                participants: parsedData.participants,
                mediaFolderPath: mediaFolderPath
            )
            
        } catch {
            try? FileManager.default.removeItem(at: tempDir)
            if error is ImportError {
                throw error
            }
            throw ImportError.zipExtractionError(error.localizedDescription)
        }
    }
    
    private nonisolated static func detectMessageType(content: String, sender: String) -> MessageType {
        if content.contains("image omitted") || 
           content.contains("video omitted") || 
           content.contains("audio omitted") ||
           content.contains("sticker omitted") ||
           content.contains("GIF omitted") ||
           content.contains("document omitted") {
            return .media
        } else if content.contains("This message was deleted") || content.contains("message deleted") {
            return .deleted
        } else if sender.isEmpty || content.contains("changed the subject") || content.contains("changed the group") {
            return .system
        } else {
            return .text
        }
    }
    
    func getSupportedFileTypes() -> [String] {
        return ["txt", "zip"]
    }
}

// MARK: - Conversation Creation Helper

extension ParsedConversationData {
    @MainActor
    func createConversation(in modelContext: ModelContext) -> Conversation {
        let conversation = Conversation(title: title, mediaFolderPath: mediaFolderPath)
        modelContext.insert(conversation)
        
        // Create participants
        for (name, count) in participants {
            let participant = Participant(name: name)
            participant.messageCount = count
            conversation.participants.append(participant)
        }
        
        // Create messages
        for msgData in messages {
            let message = Message(
                timestamp: msgData.timestamp,
                sender: msgData.sender,
                content: msgData.content,
                messageType: msgData.messageType
            )
            message.conversation = conversation
            conversation.messages.append(message)
        }
        
        try? modelContext.save()
        
        return conversation
    }
}
