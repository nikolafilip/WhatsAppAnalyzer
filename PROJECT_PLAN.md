# WhatsApp Conversation Analyzer - macOS App

## Project Overview
A native macOS application that analyzes WhatsApp conversation exports and displays interactive dashboards with conversation statistics, patterns, and insights.

## Core Features

### Phase 1: MVP (Manual Export)
- [x] Import WhatsApp chat exports (ZIP or TXT files)
- [x] Parse conversation data (messages, timestamps, senders)
- [x] Basic analytics dashboard:
  - Message count per person
  - Word count statistics
  - Message frequency over time
  - Most active hours/days
  - Emoji usage analysis
  - Media file statistics
- [x] Export analytics reports (PDF, JSON)
- [x] Privacy-first: all data stays local

### Phase 2: Enhanced Analytics
- [ ] Sentiment analysis of conversations
- [ ] Conversation topic extraction
- [ ] Response time analysis
- [ ] Word cloud generation
- [ ] Timeline visualization with filters
- [ ] Group chat dynamics analysis
- [ ] Search functionality across conversations

### Phase 3: WhatsApp Integration (Stretch Goal)
- [ ] WhatsApp Web API integration
- [ ] QR code authentication
- [ ] Real-time conversation sync
- [ ] Automatic backup and analytics

## Technical Architecture

### Platform
- **Framework**: SwiftUI (modern, native macOS experience)
- **Minimum macOS Version**: macOS 13.0 (Ventura)
- **Language**: Swift 5.9+
- **Data Persistence**: Core Data or SwiftData

### Data Processing Pipeline
1. **Import Layer**: Handle ZIP extraction and file parsing
2. **Parser Layer**: Parse WhatsApp export format (TXT and JSON if available)
3. **Analytics Engine**: Calculate statistics and generate insights
4. **Visualization Layer**: Charts, graphs, and interactive UI
5. **Export Layer**: Generate reports in multiple formats

### Key Libraries/Dependencies
- **Charts**: Swift Charts (native, macOS 13+)
- **ZIP Handling**: ZIPFoundation
- **NLP**: NaturalLanguage framework (for sentiment/topic analysis)
- **PDF Generation**: Core Graphics / PDFKit

## WhatsApp Export Format Support

### TXT Export (Standard)
```
[DD/MM/YY, HH:MM:SS] Sender Name: Message content
```
- Handle media messages (omitted, <Media omitted>)
- Handle deleted messages
- Parse multiline messages
- Handle system messages

### ZIP Export
- Extract chat history
- Process attached media files
- Maintain media references

## UI/UX Design

### Main Window Layout
```
┌─────────────────────────────────────────────────────────┐
│  Sidebar    │  Main Content Area                        │
│             │                                           │
│  📁 Import  │  ┌─────────────────────────────────────┐  │
│  📊 Dashboard│  │         Overview Cards              │  │
│  👥 People  │  └─────────────────────────────────────┘  │
│  📈 Stats   │  ┌─────────────────────────────────────┐  │
│  🔍 Search  │  │         Interactive Charts          │  │
│             │  └─────────────────────────────────────┘  │
│             │  ┌─────────────────────────────────────┐  │
│             │  │         Detailed Tables             │  │
│             │  └─────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────┘
```

### Dashboard Components
1. **Overview Cards**: Total messages, participants, date range, media count
2. **Activity Charts**: Messages per day/week/month, hourly activity heatmap
3. **Participant Stats**: Individual contribution charts, response patterns
4. **Content Analysis**: Emoji usage, word frequency, sentiment trends
5. **Timeline**: Scrollable conversation timeline with zoom

## Privacy & Security
- All data processing happens locally
- No cloud storage or external API calls (except optional WhatsApp Web)
- Secure handling of exported files
- Option to encrypt stored data
- Automatic cleanup of temporary files

## Development Phases

### Phase 1: Foundation (Week 1-2)
- [ ] Project setup and architecture
- [ ] File import and ZIP extraction
- [ ] Basic WhatsApp TXT parser
- [ ] Data models and persistence
- [ ] Basic UI shell

### Phase 2: Analytics Core (Week 3-4)
- [ ] Statistics calculation engine
- [ ] Dashboard UI implementation
- [ ] Chart components (Swift Charts)
- [ ] Basic export functionality

### Phase 3: Polish & Features (Week 5-6)
- [ ] Advanced analytics (sentiment, topics)
- [ ] Search and filtering
- [ ] Report generation
- [ ] UI refinements and animations
- [ ] Error handling and edge cases

### Phase 4: Distribution (Week 7-8)
- [ ] App icon and branding
- [ ] Mac App Store preparation
- [ ] Code signing and notarization
- [ ] Documentation and help guides

## File Structure

```
WhatsAppAnalyzer/
├── App/
│   ├── WhatsAppAnalyzerApp.swift
│   └── AppDelegate.swift
├── Core/
│   ├── Models/
│   │   ├── Conversation.swift
│   │   ├── Message.swift
│   │   ├── Participant.swift
│   │   └── AnalyticsResult.swift
│   ├── Services/
│   │   ├── ImportService.swift
│   │   ├── ParserService.swift
│   │   ├── AnalyticsEngine.swift
│   │   └── ExportService.swift
│   └── Persistence/
│       └── CoreDataStack.swift
├── Features/
│   ├── Import/
│   ├── Dashboard/
│   ├── Analytics/
│   └── Export/
├── UI/
│   ├── Components/
│   └── Views/
└── Resources/
    └── Assets.xcassets
```

## Success Metrics
- Successfully parse 95%+ of standard WhatsApp exports
- Handle conversations up to 100,000 messages smoothly
- Generate dashboard in under 3 seconds for average conversation
- Zero data privacy concerns (everything local)

## Future Enhancements
- iOS companion app
- Time-based trend analysis
- Relationship health scoring (fun feature)
- Comparison between multiple conversations
- iCloud sync (optional, encrypted)
- Siri Shortcuts integration

---

**Created**: January 29, 2026
**Status**: Planning Phase
**Next Steps**: Initialize Xcode project and begin Phase 1 development
