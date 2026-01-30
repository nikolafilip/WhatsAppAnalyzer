# WhatsApp Analyzer MVP Development

You are developing a native macOS application called "WhatsApp Analyzer" using SwiftUI and SwiftData. This app analyzes WhatsApp conversation exports and displays interactive dashboards.

## Project Context

**Tech Stack:**
- Framework: SwiftUI (macOS 13.0+)
- Language: Swift 5.9+
- Persistence: SwiftData
- Charts: Swift Charts (native)

**Project Structure:**
```
WhatsAppAnalyzer/
├── App/
│   └── WhatsAppAnalyzerApp.swift
├── Core/
│   ├── Models/
│   │   ├── Conversation.swift
│   │   ├── Message.swift
│   │   └── Participant.swift
│   └── Services/
│       ├── ImportService.swift
│       ├── WhatsAppParser.swift
│       ├── AnalyticsEngine.swift
│       └── ExportService.swift
├── Features/
│   ├── Dashboard/
│   │   └── DashboardView.swift
│   ├── Activity/
│   │   └── ActivityChartsView.swift
│   ├── Participants/
│   │   └── ParticipantsView.swift
│   └── Import/
│       └── ImportView.swift
└── UI/
    └── Components/
        └── StatCard.swift
```

## Your Task

Read the features.json file to see the complete list of MVP features. Work through features in order of priority (critical first, then high, then medium, then low). 

**CRITICAL RULES:**
1. ONLY modify files in the project directory - DO NOT modify features.json
2. After implementing a feature, verify it works by:
   - Building the project (cmd+B in Xcode or `xcodebuild`)
   - Testing the functionality
   - Marking the feature complete ONLY in your response
3. If build fails or tests fail, fix the issues before moving on
4. Always write clean, well-documented Swift code
5. Follow SwiftUI and SwiftData best practices
6. Handle errors gracefully with appropriate user feedback

## WhatsApp Export Format to Parse

Standard format:
```
[DD/MM/YY, HH:MM:SS] Sender Name: Message content here
```

Handle these variations:
- Different date formats (US: MM/DD/YY, EU: DD/MM/YY)
- Multiline messages (next line doesn't start with [)
- Media messages: "<Media omitted>"
- System messages: no sender name
- Deleted messages: "This message was deleted"

## Development Approach

For each feature:
1. Read the feature specification in features.json
2. Create/modify necessary Swift files
3. Build and verify compilation
4. Test the functionality
5. Move to next feature when complete

## Current Status Check

Check the logs/development_log.md to see what has been completed so far.

## Completion Signal

When you have completed ALL features marked as passes: true in features.json AND the MVP criteria are met, output:
<promise>MVP_COMPLETE</promise>

If you encounter blockers that prevent progress, output:
<promise>BLOCKED: [description of blocker]</promise>

DO NOT mark features complete in features.json - just report status in your response.
