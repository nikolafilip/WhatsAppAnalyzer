# Agent Rules for WhatsAppAnalyzer

This file contains mandatory rules that all AI agents must follow when working on this project.

## Critical Rules

### 1. Build Before Testing
**MANDATORY**: Always build the project before telling the user to test changes.

```bash
# Swift Package Manager projects
swift build

# Xcode projects
xcodebuild
```

Never say "try running it now" without first confirming the build succeeds.

### 2. Incremental Development
Build and verify after EVERY change:
- Create/modify ONE file or small group of related files
- Run build immediately to verify it compiles
- Fix any errors before proceeding
- Never create multiple files without building in between

### 3. No Manual .xcodeproj Creation
**NEVER** manually create .xcodeproj files. They require precise UUIDs that are nearly impossible to generate correctly.

Instead:
- Create source files in proper directory structure
- Use `swift package init` for new projects
- Use Xcode GUI for project creation if needed

### 4. Protect User Data
**NEVER** commit user data files, especially WhatsApp chat exports (ZIP, TXT files containing real messages).

- Test data belongs in `test-data/` directory (already gitignored)
- Real user conversations must NEVER be committed to git
- Check `test-data/` first if test data is needed

### 5. Don't Modify features.json
Only modify source code files. The features.json file is managed separately.

## Development Workflow

### For Each Change:
1. Make the code change
2. Build immediately (`swift build` or `xcodebuild`)
3. Verify zero errors
4. Only then tell user to test

### Error Handling:
- If build fails: STOP and fix immediately
- Do not proceed with new work until build succeeds
- Test functionality only after successful build

## Code Quality

- Write clean, well-documented Swift code
- Follow SwiftUI and SwiftData best practices
- Handle errors gracefully with appropriate user feedback
- Use proper error handling (do-catch, optionals, etc.)

## Project Structure

Respect the existing project structure:
```
WhatsAppAnalyzer/
├── App/           # Application entry point
├── Core/          # Models and Services
├── Features/      # UI Views by feature
└── UI/            # Shared UI components
```

## Communication

- Be concise and direct
- Don't provide unnecessary explanations unless asked
- Focus on the specific task at hand
- One word answers are best when appropriate

---

**Failure to follow these rules will result in wasted time and broken builds.**
