# Project Log System Specification

## Overview
This document defines the logging system for the WhatsApp Analyzer project. All development activity, decisions, and context must be logged here so future agents can quickly understand the project state and continue development seamlessly.

## Log File Locations

### Primary Logs
- `/logs/development_log.md` - Main development activities and progress
- `/logs/decisions_log.md` - Key architectural and design decisions
- `/logs/issues_log.md` - Bugs, blockers, and their resolutions
- `/logs/context_log.md` - Project context, assumptions, and important notes

### Session Logs
- `/logs/sessions/session_YYYY-MM-DD_HH-MM.md` - Individual session records
- `/logs/sessions/current_session.md` - Always points to latest session

## Log Format

### Development Log Entry Format
```markdown
## YYYY-MM-DD HH:MM
**Agent**: [Agent Name/ID]
**Session**: [Session ID]
**Files Modified**: [List of files]

### Changes
- [ ] Description of change 1
- [ ] Description of change 2

### Code Snippets (if relevant)
```swift
// Important code changes
```

### Decisions Made
- Decision 1 and rationale
- Decision 2 and rationale

### Next Steps
- [ ] Next action item 1
- [ ] Next action item 2
```

### Decision Log Entry Format
```markdown
## YYYY-MM-DD HH:MM
**Decision**: [Brief title]
**Status**: [Proposed | Accepted | Rejected | Superseded]
**Context**: [Why this decision was needed]
**Options Considered**:
1. Option A - pros/cons
2. Option B - pros/cons
**Decision**: [What was chosen]
**Rationale**: [Why this option was selected]
**Impact**: [What parts of the system are affected]
**Date Implemented**: [When decision was executed]
```

## Context Preservation Rules

### Must Log
1. **Every file creation/modification** with purpose
2. **Every architectural decision** with rationale
3. **Every dependency added** with justification
4. **Every bug or issue** encountered and how it was resolved
5. **Any assumptions** made about the codebase or requirements
6. **Any incomplete work** or TODOs left behind
7. **Any test cases** written and their coverage

### Must Include
1. **File paths** for all code changes
2. **Line numbers** for significant edits
3. **Code context** (3-5 lines before/after changes)
4. **Why** the change was made, not just what was changed
5. **Testing notes** - what was tested and results
6. **Environment info** - Swift version, macOS version, Xcode version

## Session Handoff Checklist

When ending a session, update `/logs/context_log.md` with:

```markdown
## Session End: YYYY-MM-DD HH:MM
**Current Status**: [Where we are in the project]
**Last Worked On**: [Specific feature/component]
**State of Code**:
- [ ] Compiles: Yes/No
- [ ] Tests Passing: Yes/No/Partial
- [ ] Known Issues: [List any]

**Immediate Next Steps**:
1. [Specific action 1]
2. [Specific action 2]

**Blockers**:
- [Any blockers or needs for next agent]

**Important Context**:
- [Any critical info next agent needs to know]

**Environment**:
- Swift Version: [X.X]
- Xcode Version: [X.X]
- macOS Version: [X.X]
- Dependencies: [List with versions]
```

## Quick Start for New Agents

When you start working on this project:

1. **Read this file first** to understand the logging system
2. **Read `/logs/context_log.md`** for current project state
3. **Read `/logs/development_log.md`** for recent changes
4. **Check `/logs/decisions_log.md`** for architectural choices
5. **Start a new session log** in `/logs/sessions/`
6. **Update `current_session.md`** to point to your session

## Version Control (Git)

This project uses **Git** for version control. All development activity is tracked through:

### Git Workflow

**Ralph Wiggum (Autonomous Development):**
- Ralph auto-commits after each iteration
- Commit messages follow pattern: `[TYPE] Description`
- Types: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`

**Manual Development:**
```bash
# After making changes
git add .
git commit -m "[TYPE] Brief description"

# Commit message examples:
git commit -m "feat: Add WhatsApp TXT parser"
git commit -m "fix: Handle multiline messages in parser"
git commit -m "docs: Update README with usage instructions"
git commit -m "refactor: Simplify analytics calculation"
git commit -m "test: Add unit tests for parser"
git commit -m "chore: Update .gitignore for Xcode"
```

### What's Tracked
✅ **Committed to Git:**
- All Swift source files
- Configuration files (Package.swift, project files)
- Documentation (README, docs, logs)
- Test files and sample data
- Xcode project files (except user data)
- This logging system

❌ **Ignored (in .gitignore):**
- Build artifacts (DerivedData/, .build/)
- Xcode user settings (xcuserdata/)
- macOS system files (.DS_Store)
- Ralph state files (.ralph/)
- Temporary files
- Real user data (WhatsApp exports)

### Viewing History
```bash
# See recent commits
git log --oneline -10

# See what changed in last commit
git show --stat

# See Ralph's auto-commits
git log --oneline --grep="ralph"
```

### Log Files Version Control

All log files are version controlled (committed to git). This provides:
- History of all decisions and changes
- Ability to see evolution of the project
- Audit trail of what was done when
- Seamless handoff between agents

Commit message format for log updates:
```
[LOG] Brief description of what was logged
- More details if needed
```

---

**Created**: January 29, 2026
**Maintained By**: All development agents
**Last Updated**: January 29, 2026
