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

class ImportService {
    private let parser = WhatsAppParser()
    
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
    
    func importFile(from url: URL, progress: (@MainActor (String, Double) -> Void)?) async throws -> ParsedConversationData {
        let fileExtension = url.pathExtension.lowercased()
        
        switch fileExtension {
        case "txt":
            return try await importTXTFile(from: url, progress: progress)
        case "zip":
            return try await importZIPFile(from: url, progress: progress)
        default:
            throw ImportError.unsupportedFileType(fileExtension)
        }
    }
    
    private func importTXTFile(from url: URL, progress: (@MainActor (String, Double) -> Void)?) async throws -> ParsedConversationData {
        let fileName = url.deletingPathExtension().lastPathComponent
        
        await MainActor.run {
            progress?("Reading file...", 0.05)
        }
        
        // Read file
        let content = try String(contentsOf: url, encoding: .utf8)
        
        await MainActor.run {
            progress?("Parsing messages...", 0.10)
        }
        
        // Parse on background thread
        let parser = self.parser
        let messages = await Task.detached(priority: .high) {
            parser.parse(from: content)
        }.value
        
        guard !messages.isEmpty else {
            throw ImportError.parseError("No valid messages found in file")
        }
        
        await MainActor.run {
            progress?("Processing \(messages.count) messages...", 0.30)
        }
        
        // Count participants and convert to parsed format
        var participantCounts: [String: Int] = [:]
        let messageData = messages.map { msg -> ParsedMessage in
            if !msg.sender.isEmpty {
                participantCounts[msg.sender, default: 0] += 1
            }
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
    
    private func importZIPFile(from url: URL, progress: (@MainActor (String, Double) -> Void)?) async throws -> ParsedConversationData {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        
        do {
            await MainActor.run {
                progress?("Extracting ZIP...", 0.05)
            }
            
            try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
            
            // Use Process to unzip
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
            task.arguments = ["-q", url.path, "-d", tempDir.path]
            
            try task.run()
            task.waitUntilExit()
            
            guard task.terminationStatus == 0 else {
                throw ImportError.zipExtractionError("Unzip failed")
            }
            
            // Find all files recursively
            let allFiles = try getAllFilesRecursively(at: tempDir)
            
            // Find chat file
            let txtFiles = allFiles.filter { 
                $0.pathExtension.lowercased() == "txt" || $0.lastPathComponent.hasSuffix(".txt")
            }
            
            guard txtFiles.count == 1 else {
                throw ImportError.zipExtractionError(txtFiles.isEmpty ? "No chat file found" : "Multiple chat files found")
            }
            
            // Find and copy media files in background
            let mediaExtensions = Set(["jpg", "jpeg", "png", "gif", "webp", "mp4", "mov", "heic", "heif"])
            let mediaFiles = allFiles.filter { mediaExtensions.contains($0.pathExtension.lowercased()) }
            
            await MainActor.run {
                progress?("Found \(mediaFiles.count) media files...", 0.15)
            }
            
            var mediaFolderPath: String? = nil
            
            if !mediaFiles.isEmpty {
                let documentsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
                let mediaDir = documentsDir.appendingPathComponent("WhatsAppAnalyzer/Media").appendingPathComponent(UUID().uuidString)
                try FileManager.default.createDirectory(at: mediaDir, withIntermediateDirectories: true)
                
                // Copy media files concurrently
                let totalMedia = mediaFiles.count
                let mediaChunkSize = 50
                let chunks = stride(from: 0, to: totalMedia, by: mediaChunkSize).map { start in
                    Array(mediaFiles[start..<min(start + mediaChunkSize, totalMedia)])
                }
                
                var copiedCount = 0
                for (index, chunk) in chunks.enumerated() {
                    await withTaskGroup(of: Void.self) { group in
                        for file in chunk {
                            group.addTask {
                                let dest = mediaDir.appendingPathComponent(file.lastPathComponent)
                                try? FileManager.default.copyItem(at: file, to: dest)
                            }
                        }
                    }
                    
                    copiedCount += chunk.count
                    let progressValue = 0.15 + (0.15 * Double(copiedCount) / Double(totalMedia))
                    await MainActor.run {
                        progress?("Copying media \(copiedCount)/\(totalMedia)...", progressValue)
                    }
                }
                
                mediaFolderPath = mediaDir.path
            }
            
            // Parse chat file
            await MainActor.run {
                progress?("Parsing chat...", 0.35)
            }
            
            let txtFile = txtFiles.first!
            let fileName = txtFile.deletingPathExtension().lastPathComponent
            
            let content = try String(contentsOf: txtFile, encoding: .utf8)
            let parser = self.parser
            let messages = await Task.detached(priority: .high) {
                parser.parse(from: content)
            }.value
            
            guard !messages.isEmpty else {
                throw ImportError.parseError("No valid messages found")
            }
            
            await MainActor.run {
                progress?("Processing \(messages.count) messages...", 0.40)
            }
            
            // Process messages
            var participantCounts: [String: Int] = [:]
            let messageData = messages.map { msg -> ParsedMessage in
                if !msg.sender.isEmpty {
                    participantCounts[msg.sender, default: 0] += 1
                }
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
        if let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil) {
            for case let fileURL as URL in enumerator {
                var isDirectory: ObjCBool = false
                if FileManager.default.fileExists(atPath: fileURL.path, isDirectory: &isDirectory) {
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
    func createConversation(in modelContext: ModelContext, progress: ((String, Double) -> Void)? = nil) -> Conversation {
        let conversation = Conversation(title: title, mediaFolderPath: mediaFolderPath)
        modelContext.insert(conversation)
        
        // Create participants
        for (name, count) in participants {
            let participant = Participant(name: name)
            participant.messageCount = count
            conversation.participants.append(participant)
        }
        
        progress?("Creating \(messages.count) messages...", 0.55)
        
        // Create messages in batches
        let totalMessages = messages.count
        let batchSize = 1000
        
        for (index, msgData) in messages.enumerated() {
            let message = Message(
                timestamp: msgData.timestamp,
                sender: msgData.sender,
                content: msgData.content,
                messageType: msgData.messageType
            )
            message.conversation = conversation
            conversation.messages.append(message)
            
            // Update progress every batch
            if (index + 1) % batchSize == 0 {
                let progressValue = 0.55 + (0.35 * Double(index + 1) / Double(totalMessages))
                progress?("Creating messages \(index + 1)/\(totalMessages)...", progressValue)
            }
        }
        
        progress?("Saving...", 0.95)
        
        do {
            try modelContext.save()
        } catch {
            print("Error saving: \(error)")
        }
        
        return conversation
    }
}
