import Foundation
import SwiftData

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
    
    @MainActor
    func importFile(from url: URL, modelContext: ModelContext) async throws -> Conversation {
        let fileExtension = url.pathExtension.lowercased()
        
        switch fileExtension {
        case "txt":
            return try await importTXTFile(from: url, modelContext: modelContext)
        case "zip":
            return try await importZIPFile(from: url, modelContext: modelContext)
        default:
            throw ImportError.unsupportedFileType(fileExtension)
        }
    }
    
    @MainActor
    private func importTXTFile(from url: URL, modelContext: ModelContext) async throws -> Conversation {
        do {
            let content = try String(contentsOf: url, encoding: .utf8)
            let fileName = url.deletingPathExtension().lastPathComponent
            let conversation = parser.parseConversations(from: content, title: fileName)
            
            guard let conversation = conversation else {
                throw ImportError.parseError("No valid messages found in file")
            }
            
            modelContext.insert(conversation)
            try modelContext.save()
            
            return conversation
        } catch {
            if error is ImportError {
                throw error
            }
            throw ImportError.fileReadError(error.localizedDescription)
        }
    }
    
    @MainActor
    private func importZIPFile(from url: URL, modelContext: ModelContext) async throws -> Conversation {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        
        do {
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
            
            let txtFile = txtFiles.first!
            return try await importTXTFile(from: txtFile, modelContext: modelContext)
            
        } catch {
            try? FileManager.default.removeItem(at: tempDir)
            if error is ImportError {
                throw error
            }
            throw ImportError.zipExtractionError(error.localizedDescription)
        }
    }
    
    func getSupportedFileTypes() -> [String] {
        return ["txt", "zip"]
    }
}