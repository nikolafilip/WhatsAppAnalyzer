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

**CRITICAL RULES - FOLLOW EXACTLY:**
1. ONLY modify files in the project directory - DO NOT modify features.json
2. **INCREMENTAL DEVELOPMENT MANDATORY**: Build and verify after EVERY change
   - Create/modify ONE file or small group of related files
   - Run `xcodebuild` immediately to verify it compiles
   - Fix any errors before proceeding
   - Never create multiple files without building in between
3. **DO NOT create .xcodeproj files manually** - they require precise UUIDs that are nearly impossible to generate correctly
   - Instead: Create source files in proper directory structure
   - If no project exists, use Xcode GUI or `swift package init` to create one
4. After implementing a feature:
   - Build the project (`xcodebuild` or cmd+B in Xcode)
   - Verify compilation succeeds with zero errors
   - Test the functionality
   - Mark the feature complete ONLY in your response
5. If build fails, STOP and fix immediately before any new work
6. Always write clean, well-documented Swift code
7. Follow SwiftUI and SwiftData best practices
8. Handle errors gracefully with appropriate user feedback
9. **NEVER commit user data files** - especially WhatsApp chat exports (ZIP, TXT files containing real messages)
   - Test data belongs in `test-data/` directory (already created, gitignored)
   - Real user conversations must NEVER be committed to git
   - If you need test data for development, check if files exist in `test-data/` first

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

## Project Initialization (F01)

**DO NOT manually create .xcodeproj files** - the internal format requires precise UUIDs and is extremely error-prone.

Instead, choose ONE of these approaches:
1. **Recommended**: Use Swift Package Manager
   - Run: `swift package init --type executable --name WhatsAppAnalyzer`
   - Modify Package.swift to add macOS platform and dependencies
   - Build with: `swift build`

2. **Alternative**: Create project via Xcode GUI manually, then Ralph adds source files
   - If choosing this, Ralph should only create/modify .swift files, not the .xcodeproj

3. **Hybrid**: Create a minimal working project structure first:
   - Start with just App/ main entry point and one model
   - Verify it builds
   - Add features incrementally

## Development Approach

**INCREMENTAL BUILD MANDATORY - NO EXCEPTIONS:**

For each feature:
1. Read the feature specification in features.json
2. Plan the minimal set of files needed (1-3 files max)
3. **Create/modify files ONE AT A TIME**
4. **After EACH file: run `xcodebuild` or `swift build`**
5. **If build fails: fix immediately, do not continue**
6. Only when build succeeds: move to next file/feature
7. Test the functionality
8. Move to next feature when complete

**ANTI-PATTERN TO AVOID:**
- ❌ Creating 15 Swift files at once, then trying to build
- ❌ Hand-crafting .pbxproj files with made-up UUIDs
- ❌ Assuming code works without building

**CORRECT PATTERN:**
- ✅ Create App entry point → build → verify
- ✅ Add one model → build → verify
- ✅ Add one service → build → verify
- ✅ Continue incrementally

## Current Status Check

Check the logs/development_log.md to see what has been completed so far.

## Completion Signal

When you have completed ALL features marked as passes: true in features.json AND the MVP criteria are met, output:
<promise>MVP_COMPLETE</promise>

If you encounter blockers that prevent progress, output:
<promise>BLOCKED: [description of blocker]</promise>

DO NOT mark features complete in features.json - just report status in your response.
