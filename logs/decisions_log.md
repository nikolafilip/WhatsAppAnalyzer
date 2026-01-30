# Decisions Log

## 2026-01-29 20:00 - Architecture: SwiftUI vs AppKit
**Status**: Accepted
**Context**: Need to choose UI framework for macOS app

**Options Considered**:
1. **AppKit (NSWindow/NSView)**
   - Pros: Most mature, most customizable, existing macOS patterns
   - Cons: Verbose, older patterns, steeper learning curve
   
2. **SwiftUI** ✅
   - Pros: Modern, declarative, integrates well with Swift Charts, faster development
   - Cons: Less mature for macOS, some limitations compared to AppKit

**Decision**: Use SwiftUI
**Rationale**: Speed of development, native Swift Charts integration, modern patterns suitable for this data visualization app. Can drop down to AppKit if needed for specific components.
**Impact**: All UI code, chart implementations, data binding
**Date Implemented**: January 29, 2026

---

## 2026-01-29 20:00 - Minimum macOS Version
**Status**: Accepted
**Context**: Need to decide minimum OS support for features vs user base

**Options Considered**:
1. **macOS 12.0 (Monterey)**
   - Pros: Larger user base
   - Cons: No Swift Charts (need 3rd party), no SwiftData
   
2. **macOS 13.0 (Ventura)** ✅
   - Pros: Swift Charts native, SwiftData available, modern features
   - Cons: Smaller user base (~70% of active Macs)

**Decision**: Target macOS 13.0+
**Rationale**: Swift Charts is essential for the dashboard experience. Using native frameworks reduces dependencies and ensures better performance. Users on older systems can use the web version (if built later).
**Impact**: Minimum deployment target, available APIs, potential user base
**Date Implemented**: January 29, 2026

---

## 2026-01-29 20:00 - Data Persistence Strategy
**Status**: Accepted
**Context**: Need to store parsed conversations and analytics results

**Options Considered**:
1. **Core Data**
   - Pros: Mature, battle-tested, sophisticated querying
   - Cons: Verbose, older API, more complex
   
2. **SwiftData** ✅
   - Pros: Modern Swift-native API, integrates with SwiftUI, simpler
   - Cons: Newer (macOS 14+ for full features), but basic features work on 13+

3. **SQLite directly**
   - Pros: Full control, fast
   - Cons: More boilerplate, manual schema management

**Decision**: Use SwiftData (with Core Data fallback if needed)
**Rationale**: SwiftData is the future of Apple persistence, cleaner syntax, better SwiftUI integration. If we hit limitations, we can migrate to Core Data.
**Impact**: Data models, persistence layer, query patterns
**Date Implemented**: January 29, 2026

---

## 2026-01-29 20:00 - WhatsApp Integration Approach
**Status**: Accepted
**Context**: User wants both manual export and direct WhatsApp access

**Options Considered**:
1. **Direct WhatsApp Business API**
   - Pros: Official, robust
   - Cons: Requires business account, expensive, complex approval

2. **WhatsApp Web scraping/automation**
   - Pros: Can access all chats
   - Cons: Violates ToS, fragile, requires QR login

3. **Manual export only (initial)** ✅
   - Pros: Simple, works immediately, privacy-friendly
   - Cons: User must manually export

4. **WhatsApp Web integration (Phase 3 stretch)**
   - Pros: Convenience
   - Cons: Technical complexity, potential ToS issues

**Decision**: Start with manual export, evaluate WhatsApp Web for Phase 3
**Rationale**: Manual export is 100% reliable and immediate. WhatsApp Web integration needs research on ToS compliance. This gives us a working product fast.
**Impact**: Initial feature set, import workflow, user experience
**Date Implemented**: January 29, 2026

---

## 2026-01-29 20:00 - Parsing Strategy for WhatsApp Exports
**Status**: Accepted
**Context**: WhatsApp exports vary by locale, date format, and device

**Options Considered**:
1. **Regex-based parser**
   - Pros: Fast, handles standard formats well
   - Cons: Fragile with edge cases, hard to maintain

2. **State machine parser** ✅
   - Pros: Handles multiline messages, more robust, easier to extend
   - Cons: More initial code

3. **Machine learning/parser combinator**
   - Pros: Very flexible
   - Cons: Overkill, adds dependencies

**Decision**: State machine parser with regex helpers
**Rationale**: WhatsApp format is line-based but has multiline messages. State machine handles this elegantly while remaining maintainable.
**Impact**: Parser implementation, error handling, supported formats
**Date Implemented**: January 29, 2026

---

## 2026-01-29 20:00 - Analytics Calculation Approach
**Status**: Proposed
**Context**: Need to calculate statistics efficiently for large conversations

**Options Considered**:
1. **Real-time calculation on import**
   - Pros: Simple, immediate results
   - Cons: Slow for large conversations, blocks UI

2. **Lazy calculation with caching** ✅
   - Pros: Faster import, calculates only what's viewed
   - Cons: Slight delay when viewing new analytics

3. **Background import with progress**
   - Pros: Responsive UI, can show progress
   - Cons: More complex

**Decision**: Lazy calculation with caching (Proposed)
**Rationale**: Import speed is priority UX. User can start exploring while analytics compute in background or on-demand.
**Impact**: Analytics engine design, UI responsiveness, architecture
**Date Implemented**: Pending Phase 2 development

---

## 2026-01-29 20:15 - Development Approach: Manual vs Autonomous
**Status**: Accepted
**Context**: User wants autonomous development until MVP is complete with testing after each change

**Options Considered**:
1. **Manual development with agents**
   - Pros: More control, can guide each step
   - Cons: Time-consuming, requires constant attention
   
2. **Ralph Wiggum autonomous loop** ✅
   - Pros: Self-correcting, iterative, tests after each change, works autonomously
   - Cons: Less granular control, requires good upfront planning

3. **GitHub Actions / CI automation**
   - Pros: Automated testing, consistent environment
   - Cons: Doesn't handle iterative development, just testing

**Decision**: Use Ralph Wiggum autonomous agentic loop
**Rationale**: 
- Perfect for iterative development with testing after each iteration
- Self-correcting: agent sees previous work and fixes mistakes
- Tasks mode breaks complex project into manageable chunks
- Can run autonomously until MVP complete
- Works with OpenCode, Claude Code, or Codex

**Configuration**:
- Tasks mode enabled
- Max iterations: 50 (safety limit)
- Features defined in features.json (15 total)
- Completion promise: `<promise>MVP_COMPLETE</promise>`

**Impact**: Entire MVP development workflow, iteration structure, testing approach
**Date Implemented**: January 29, 2026

---

*More decisions will be logged here as development progresses*

**Last Updated**: January 29, 2026
