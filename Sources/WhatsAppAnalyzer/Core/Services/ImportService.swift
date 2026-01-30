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
    let participants: [String: Int]
    let mediaFolderPath: String?
}

// MARK: - Import Service

final class ImportService {
    private let parser = WhatsAppParser()
    private var progressHandler: (@MainActor (String, Double) -> Void)?
    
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
    
    func setProgressHandler(_ handler: @escaping @MainActor (String, Double) -> Void) {
        progressHandler = handler
    }
    
    nonisolated func importFile(from url: URL) async throws -> ParsedConversationData {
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
    
    nonisolated private func importTXTFile(from url: URL) async throws -> ParsedConversationData {
        let fileName = url.deletingPathExtension().lastPathComponent
        let progress = progressHandler
        
        await MainActor.run {
            progress?("Reading file...", 0.05)
        }
        
        // Read and parse on background thread
        let content = try String(contentsOf: url, encoding: .utf8)
        
        await MainActor.run {
            progress?("Parsing messages...", 0.10)
        }
        
        let messages = parser.parse(from: content)
        
        guard !messages.isEmpty else {
            throw ImportError.parseError("No valid messages found in file")
        }
        
        let messageCount = messages.count
        await MainActor.run {
            progress?("Processing \(messageCount) messages...", 0.30)
        }
        
        // Count participants
        var participantCounts: [String: Int] = [:]
        for message in messages {
            if !message.sender.isEmpty {
                participantCounts[message.sender, default: 0] += 1
            }
        }
        
        // Convert to parsed format
        let messageData = messages.map { msg -> ParsedMessage in
            let type = ImportService.detectMessageType(content: msg.content, sender: msg.sender)
            return ParsedMessage(
                timestamp: msg.timestamp,
                sender: msg.sender,
                content: msg.content,
                messageType: type
            )
        }
        
        await MainActor.run {
            progress?("Finalizing...", 0.50)
        }
        
        return ParsedConversationData(
            title: fileName,
            messages: messageData,
            participants: participantCounts,
            mediaFolderPath: nil
        )
    }
    
    private func importZIPFile(from url: URL) async throws -> ParsedConversationData {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let progress = progressHandler
        
        do {
            await MainActor.run {
                progress?("Extracting ZIP...", 0.05)
            }
            
            try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
            
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
            task.arguments = ["-q", url.path, "-d", tempDir.path]
            
            try task.run()
            task.waitUntilExit()
            
            guard task.terminationStatus == 0 else {
                throw ImportError.zipExtractionError("Unzip failed with status \(task.terminationStatus)")
            }
            
            let allFiles = try getAllFilesRecursively(at: tempDir)
            
            // Find chat file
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
            let mediaExtensions = Set(["jpg", "jpeg", "png", "gif", "webp", "mp4", "mov", "heic", "heif"])
            let mediaFiles = allFiles.filter { mediaExtensions.contains($0.pathExtension.lowercased()) }
            let mediaFilesCount = mediaFiles.count
            
            await MainActor.run {
                progress?("Found \(mediaFilesCount) media files...", 0.15)
            }
            
            // Copy media files
            var mediaFolderPath: String? = nil
            if !mediaFiles.isEmpty {
                let documentsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
                let mediaDir = documentsDir.appendingPathComponent("WhatsAppAnalyzer/Media").appendingPathComponent(UUID().uuidString)
                try FileManager.default.createDirectory(at: mediaDir, withIntermediateDirectories: true)
                
                // Copy files with progress updates
                let totalMedia = mediaFiles.count
                for (index, file) in mediaFiles.enumerated() {
                    let destination = mediaDir.appendingPathComponent(file.lastPathComponent)
                    try FileManager.default.copyItem(at: file, to: destination)
                    
                    // Update progress every 50 files
                    if index % 50 == 0 {
                        let progressValue = 0.15 + (0.20 * Double(index) / Double(totalMedia))
                        await MainActor.run {
                            progress?("Copying media \(index)/\(totalMedia)...", progressValue)
                        }
                    }
                }
                
                mediaFolderPath = mediaDir.path
            }
            
            await MainActor.run {
                progress?("Parsing chat...", 0.35)
            }
            
            // Parse the chat file
            let txtFile = txtFiles.first!
            let fileName = txtFile.deletingPathExtension().lastPathComponent
            
            let content = try String(contentsOf: txtFile, encoding: .utf8)
            let messages = parser.parse(from: content)
            let messageCount = messages.count
            
            guard !messages.isEmpty else {
                throw ImportError.parseError("No valid messages found in file")
            }
            
            await MainActor.run {
                progress?("Processing \(messageCount) messages...", 0.40)
            }
            
            // Count participants
            var participantCounts: [String: Int] = [:]
            for message in messages {
                if !message.sender.isEmpty {
                    participantCounts[message.sender, default: 0] += 1
                }
            }
            
            // Convert to parsed format
            let messageData = messages.map { msg -> ParsedMessage in
                let type = ImportService.detectMessageType(content: msg.content, sender: msg.sender)
                return ParsedMessage(
                    timestamp: msg.timestamp,
                    sender: msg.sender,
                    content: msg.content,
                    messageType: type
                )
            }
            
            await MainActor.run {
                progress?("Finalizing...", 0.50)
            }
            
            return ParsedConversationData(
                title: fileName,
                messages: messageData,
                participants: participantCounts,
                mediaFolderPath: mediaFolderPath
            )
            
        } catch {
            try? FileManager.default.removeItem(at: tempDir)
            throw error
        }
    }
    
    private func getAllFilesRecursively(at url: URL) throws -> [URL] {
        var files: [URL] = []
        let fileManager = FileManager.default
        
        if let enumerator = fileManager.enumerator(at: url, includingPropertiesForKeys: nil) {
            for case let fileURL as URL in enumerator {
                var isDirectory: ObjCBool = false
                if fileManager.fileExists(atPath: fileURL.path, isDirectory: &isDirectory) {
                    if !isDirectory.boolValue {
                        files.append(fileURL)
                    }
                }
            }
        }
        
        return files
    }
    
    private static func detectMessageType(content: String, sender: String) -> MessageType {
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
}

// MARK: - Conversation Creation Helper

extension ParsedConversationData {
    @MainActor
    func createConversation(in modelContext: ModelContext, progressHandler: ((String, Double) -> Void)? = nil) -> Conversation {
        let conversation = Conversation(title: title, mediaFolderPath: mediaFolderPath)
        modelContext.insert(conversation)
        
        // Create participants
        for (name, count) in participants {
            let participant = Participant(name: name)
            participant.messageCount = count
            conversation.participants.append(participant)
        }
        
        progressHandler?("Creating \(messages.count) messages...", 0.60)
        
        // Create messages with progress updates
        let totalMessages = messages.count
        for (index, msgData) in messages.enumerated() {
            let message = Message(
                timestamp: msgData.timestamp,
                sender: msgData.sender,
                content: msgData.content,
                messageType: msgData.messageType
            )
            message.conversation = conversation
            conversation.messages.append(message)
            
            // Update progress every 1000 messages
            if index % 1000 == 0 && index > 0 {
                let progress = 0.60 + (0.35 * Double(index) / Double(totalMessages))
                progressHandler?("Creating messages \(index)/\(totalMessages)...", progress)
            }
        }
        
        progressHandler?("Saving...", 0.95)
        
        do {
            try modelContext.save()
        } catch {
            print("Error saving: \(error)")
        }
        
        return conversation
    }
}
