# WhatsApp Analyzer - Autonomous Development with Ralph Wiggum

This project is configured to use **Ralph Wiggum** for autonomous development. Ralph will iteratively drive OpenCode (or other agents) to build the complete MVP without manual intervention.

## 🚀 Quick Start

### 1. Install Ralph Wiggum

```bash
npm install -g @th0rgal/ralph-wiggum
```

Or with Bun:
```bash
bun add -g @th0rgal/ralph-wiggum
```

### 2. Start Autonomous Development

```bash
./run_ralph.sh
```

Or manually:
```bash
ralph --file RALPH_PROMPT.md --tasks --max-iterations 50 --allow-all
```

### 3. Monitor Progress

From another terminal:
```bash
ralph --status
```

## 📋 What's Happening

Ralph Wiggum will:
1. Read `features.json` to see all 15 MVP features
2. Work through features in priority order (critical → high → medium → low)
3. Build and test after each change
4. Self-correct if something breaks
5. Continue until MVP is complete

## 🎯 MVP Features (15 Total)

### Critical (Must Have)
1. ✅ Initialize Xcode project
2. ✅ Create SwiftData models (Conversation, Message, Participant)
3. ✅ Implement WhatsApp TXT parser
4. ✅ Implement file import service (TXT/ZIP)

### High Priority
5. ✅ Build analytics calculation engine
6. ✅ Create main UI with sidebar navigation
7. ✅ Build Dashboard with overview cards
8. ✅ Create Activity Charts with Swift Charts
9. ✅ Create Participant Statistics view
10. ✅ Create test data and verify end-to-end flow

### Medium Priority
11. ✅ Conversation list and selection
12. ✅ App icon and basic styling
13. ✅ Error handling and user feedback

### Low Priority
14. ✅ Export functionality (JSON/PDF)
15. ✅ README and usage documentation

## 🛠️ Project Structure

```
WhatsAppAnalyzer/
├── .git/                  # Git repository (initialized)
├── .gitignore            # Git ignore rules
├── features.json          # Feature list with acceptance criteria
├── RALPH_PROMPT.md        # Main prompt for Ralph
├── RALPH_README.md       # This file
├── run_ralph.sh          # Convenience script
├── PROJECT_PLAN.md       # Detailed project plan
├── LOGGING_SYSTEM.md     # Logging documentation
└── logs/                 # Development logs
    ├── development_log.md
    ├── context_log.md
    └── decisions_log.md
```

## 🌿 Git Repository

The project uses Git for version control. Ralph Wiggum will **auto-commit** changes after each iteration.

### Git Commands

```bash
# View recent commits (Ralph auto-commits after each iteration)
git log --oneline -10

# Check current status
git status

# View changes in detail
git diff

# Tag the MVP when complete
git tag -a v0.1.0 -m "MVP Complete"
```

### What Gets Committed
✅ Source code, documentation, tests, configuration
❌ Build artifacts, user data, Xcode user settings (see .gitignore)

## 📊 Monitoring Progress

Ralph tracks progress in `.ralph/ralph-tasks.md`. Check status anytime:

```bash
# View current status
ralph --status

# List all tasks
ralph --list-tasks

# Add context/hints mid-loop
ralph --add-context "Focus on fixing the date parser"
```

## ✅ Completion Criteria

MVP is complete when:
- App builds and runs on macOS 13.0+
- Can import WhatsApp TXT/ZIP exports
- Dashboard shows statistics (messages, participants, charts)
- Analytics calculate correctly
- No critical bugs

Ralph will output: `<promise>MVP_COMPLETE</promise>`

## 🛑 If Something Goes Wrong

Ralph will output: `<promise>BLOCKED: [description]</promise>` if stuck

Common issues:
1. **Build failures**: Ralph should fix these automatically
2. **Parsing errors**: Check `logs/development_log.md`
3. **Agent confusion**: Use `ralph --add-context` to add hints

## 📚 Resources

- [Ralph Wiggum Documentation](https://github.com/Th0rgal/open-ralph-wiggum)
- [Project Plan](PROJECT_PLAN.md)
- [Context Log](logs/context_log.md)

## 🎉 Expected Timeline

With 50 max iterations, Ralph should complete the MVP in approximately:
- **Critical features**: 10-15 iterations
- **High priority**: 15-25 iterations
- **Medium/Low**: 25-50 iterations

**Total**: 2-4 hours of autonomous development

---

**Ready to start?** Run `./run_ralph.sh` and watch the magic happen! ✨
