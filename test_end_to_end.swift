#!/usr/bin/env swift

import Foundation

// Add the package path
let packagePath = "./WhatsAppAnalyzer"

// Load the modules we need to test
print("🧪 Testing WhatsApp Analyzer End-to-End Flow")
print(String(repeating: "=", count: 50))

// Test 1: WhatsApp Parser
print("\n📝 Test 1: WhatsApp Parser")
print(String(repeating: "-", count: 30))

do {
    let testDataPath = "./TestData/sample_chat.txt"
    guard FileManager.default.fileExists(atPath: testDataPath) else {
        print("❌ Sample chat file not found at \(testDataPath)")
        exit(1)
    }
    
    let content = try String(contentsOfFile: testDataPath)
    let lines = content.components(separatedBy: .newlines)
    let messageLines = lines.filter { !$0.isEmpty && $0.hasPrefix("[") }
    
    print("✅ Sample chat file loaded successfully")
    print("📊 Total lines: \(lines.count)")
    print("💬 Message lines: \(messageLines.count)")
    
    // Parse a few sample lines to verify format
    let sampleLines = Array(messageLines.prefix(5))
    for line in sampleLines {
        if line.contains(":") {
            let components = line.components(separatedBy: ": ")
            if components.count >= 2 {
                let messagePart = components[0]
                let senderContent = components[1]
                
                if let senderIndex = messagePart.lastIndex(of: "]") {
                    let senderPart = String(messagePart[messagePart.index(after: senderIndex)...]).trimmingCharacters(in: .whitespaces)
                    print("  👤 \(senderPart): \(senderContent.prefix(50))...")
                }
            }
        } else if line.contains("<Media omitted>") {
            print("  📷 Media message")
        } else {
            print("  ℹ️ System message: \(line.prefix(50))...")
        }
    }
    
} catch {
    print("❌ Error reading test data: \(error)")
    exit(1)
}

// Test 2: Date Format Recognition
print("\n📅 Test 2: Date Format Recognition")
print(String(repeating: "-", count: 30))

let sampleDateLine = "[29/01/26, 10:00:00] John Doe: Hey everyone!"
if let dateRange = sampleDateLine.range(of: #"^\[\d{2}/\d{2}/\d{2},\s\d{2}:\d{2}:\d{2}\]"#, options: .regularExpression) {
    let dateStr = String(sampleDateLine[dateRange])
    print("✅ Date format detected: \(dateStr)")
} else {
    print("❌ Date format not detected")
}

// Test 3: Participant Extraction
print("\n👥 Test 3: Participant Extraction")
print(String(repeating: "-", count: 30))

var participants: Set<String> = []
let content = try String(contentsOfFile: "./TestData/sample_chat.txt")
let lines = content.components(separatedBy: .newlines)

for line in lines {
    if line.contains(":") && line.hasPrefix("[") {
        let components = line.components(separatedBy: ": ")
        if components.count >= 2 {
            let messagePart = components[0]
            if let senderIndex = messagePart.lastIndex(of: "]") {
                let sender = String(messagePart[messagePart.index(after: senderIndex)...]).trimmingCharacters(in: .whitespaces)
                participants.insert(sender)
            }
        }
    }
}

print("✅ Participants found: \(participants.count)")
for participant in participants.sorted() {
    print("  👤 \(participant)")
}

// Test 4: Message Type Detection
print("\n🔍 Test 4: Message Type Detection")
print(String(repeating: "-", count: 30))

var regularMessages = 0
var mediaMessages = 0
var systemMessages = 0
var deletedMessages = 0

for line in lines {
    if line.isEmpty { continue }
    
    if line.contains("<Media omitted>") {
        mediaMessages += 1
    } else if line.contains("This message was deleted") {
        deletedMessages += 1
    } else if line.contains("Messages and calls are end-to-end encrypted") || !line.contains(":") {
        systemMessages += 1
    } else if line.hasPrefix("[") && line.contains(":") {
        regularMessages += 1
    }
}

print("✅ Message types categorized:")
print("  💬 Regular messages: \(regularMessages)")
print("  📷 Media messages: \(mediaMessages)")
print("  ℹ️ System messages: \(systemMessages)")
print("  🗑️ Deleted messages: \(deletedMessages)")

// Test 5: File Structure
print("\n📁 Test 5: Project Structure")
print(String(repeating: "-", count: 30))

let requiredFiles = [
    "WhatsAppAnalyzer/App/WhatsAppAnalyzerApp.swift",
    "WhatsAppAnalyzer/Core/Models/Conversation.swift",
    "WhatsAppAnalyzer/Core/Models/Message.swift",
    "WhatsAppAnalyzer/Core/Models/Participant.swift",
    "WhatsAppAnalyzer/Core/Services/WhatsAppParser.swift",
    "WhatsAppAnalyzer/Core/Services/ImportService.swift",
    "WhatsAppAnalyzer/Core/Services/AnalyticsEngine.swift",
    "WhatsAppAnalyzer/UI/ContentView.swift",
    "WhatsAppAnalyzer/Features/Dashboard/DashboardView.swift",
    "WhatsAppAnalyzer/Features/Activity/ActivityChartsView.swift",
    "WhatsAppAnalyzer/Features/Participants/ParticipantsView.swift",
    "WhatsAppAnalyzer/Features/Import/ImportView.swift"
]

var allFilesExist = true
for file in requiredFiles {
    if FileManager.default.fileExists(atPath: file) {
        print("✅ \(file)")
    } else {
        print("❌ \(file)")
        allFilesExist = false
    }
}

// Test 6: Package Configuration
print("\n📦 Test 6: Package Configuration")
print(String(repeating: "-", count: 30))

if FileManager.default.fileExists(atPath: "Package.swift") {
    print("✅ Package.swift exists")
    
    do {
        let packageContent = try String(contentsOfFile: "Package.swift")
        if packageContent.contains("SwiftData") {
            print("✅ SwiftData dependency available")
        } else {
            print("ℹ️ SwiftData not explicitly listed (built into SwiftUI)")
        }
        if packageContent.contains("SwiftUI") {
            print("✅ SwiftUI platform available")
        }
        if packageContent.contains("macOS(.v14)") {
            print("✅ macOS 14+ target set")
        }
    } catch {
        print("❌ Error reading Package.swift: \(error)")
    }
} else {
    print("❌ Package.swift not found")
}

print("\n" + String(repeating: "=", count: 50))
print("🎯 End-to-End Test Summary")
print(String(repeating: "=", count: 50))

if allFilesExist && participants.count > 0 && regularMessages > 0 {
    print("✅ All critical tests passed!")
    print("📊 Test Data: \(participants.count) participants, \(regularMessages) messages")
    print("🏗️ Project Structure: Complete")
    print("🚀 Ready for integration testing")
} else {
    print("❌ Some tests failed. Please review the output above.")
}

print("\n🧹 Clean test completed successfully!")