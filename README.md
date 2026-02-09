# WhatsApp Analyzer

A native macOS application for analyzing WhatsApp conversation exports. Built with SwiftUI, SwiftData, and Swift Charts.

![App Icon](Sources/WhatsAppAnalyzer/Resources/Assets.xcassets/AppIcon.appiconset/icon_128x128.png)

## About This Project

While WhatsApp Analyzer is a fully functional application for analyzing chat exports, it also serves as a development sandbox for testing **Ralph Wiggum loops** - an iterative AI-assisted development workflow. This project takes advantage of free Kimi K2.5 access on [OpenCode](https://opencode.ai) to rapidly prototype, iterate, and refine features with AI collaboration.

## Features

- **Import WhatsApp Exports**: Import .txt or .zip files exported from WhatsApp
- **Interactive Dashboard**: View conversation statistics including message counts, participants, and date ranges
- **Activity Analytics**: Visualize message frequency with daily, weekly, and hourly charts
- **Participant Statistics**: See who messages most and analyze individual participation
- **Export Options**: Save analytics as JSON or PDF reports
- **Native macOS Experience**: Clean, modern UI following macOS Human Interface Guidelines

## Requirements

- macOS 13.0 or later
- Swift 5.9 or later
- Xcode 15.0 or later (for development)

## Installation

### From Source

1. Clone the repository:
   ```bash
   git clone https://github.com/yourusername/WhatsAppAnalyzer.git
   cd WhatsAppAnalyzer
   ```

2. Build the project:
   ```bash
   swift build
   ```

3. Run the app:
   ```bash
   swift run
   ```

### Using Xcode

1. Open `Package.swift` or create a new Xcode project
2. Build and run using Cmd+R

## Usage

### Exporting from WhatsApp

**iPhone:**
1. Open WhatsApp and go to the chat you want to analyze
2. Tap the contact/group name at the top
3. Scroll down and tap "Export Chat"
4. Choose "Without Media" (faster) or "Attach Media" (includes media references)
5. Save the file to your Mac via AirDrop, Email, or iCloud

**Android:**
1. Open WhatsApp and go to the chat
2. Tap the three dots menu → More → Export Chat
3. Choose to export without media
4. Transfer the file to your Mac

### Analyzing Conversations

1. Launch WhatsApp Analyzer
2. Click the "+" button or select "Import New" from the sidebar
3. Select your exported .txt or .zip file
4. View analytics in the Dashboard, Activity, and Participants tabs

### Understanding the Analytics

- **Dashboard**: Overview stats including total messages, unique participants, date range, and media count
- **Activity**: Charts showing message frequency over time and peak activity hours
- **Participants**: Individual statistics showing message counts and participation percentages
- **Export**: Save your analysis as JSON or PDF

## Tech Stack

- **Framework**: SwiftUI (macOS 13.0+)
- **Language**: Swift 5.9+
- **Persistence**: SwiftData
- **Charts**: Swift Charts (native)
- **Architecture**: MVVM with clean separation of concerns

## Project Structure

```
WhatsAppAnalyzer/
├── App/
│   └── WhatsAppAnalyzerApp.swift          # App entry point
├── Core/
│   ├── Models/
│   │   ├── Conversation.swift             # SwiftData model
│   │   ├── Message.swift                  # Message model
│   │   └── Participant.swift              # Participant model
│   └── Services/
│       ├── ImportService.swift            # File import logic
│       ├── WhatsAppParser.swift           # TXT parser
│       ├── AnalyticsEngine.swift          # Statistics calculation
│       └── ExportService.swift            # JSON/PDF export
├── Features/
│   ├── Dashboard/
│   │   └── DashboardView.swift            # Overview statistics
│   ├── Activity/
│   │   └── ActivityChartsView.swift       # Charts and graphs
│   ├── Participants/
│   │   └── ParticipantsView.swift         # Participant stats
│   ├── Import/
│   │   └── ImportView.swift               # File import UI
│   └── Export/
│       └── ExportView.swift               # Export options
├── UI/
│   ├── ContentView.swift                  # Main navigation
│   ├── AboutView.swift                    # About dialog
│   ├── Components/
│   │   └── StatCard.swift                 # Reusable stat cards
│   └── Styles/
│       ├── AppTheme.swift                 # Colors and fonts
│       └── StyledComponents.swift         # UI components
└── Resources/
    └── Assets.xcassets/                   # App icons and assets
```

## Architecture

The app follows a clean MVVM architecture:

- **Models**: SwiftData entities with @Model macro
- **Services**: Business logic for parsing, analytics, and import/export
- **Views**: SwiftUI views with environment-based state management
- **ViewModels**: Observable objects managing view state (where applicable)

## Error Handling

The app includes comprehensive error handling:

- **File Import**: Clear error messages for unsupported formats, corrupted files, or parsing errors
- **ZIP Extraction**: Handles password-protected or malformed ZIP files
- **User Feedback**: Progress indicators during import, success confirmations, and helpful alerts

## Known Limitations

- Supports only WhatsApp's default export format (not Google Drive/iCloud backups)
- Large conversations (100k+ messages) may take longer to process
- Media files are not displayed, only referenced

## Development

### Building

```bash
swift build
```

### Testing

```bash
swift test
```

### Running

```bash
swift run
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request. For major changes, please open an issue first to discuss what you would like to change.

## License

This project is open source and available under the MIT License.

## Acknowledgments

- App icon: Green chat icon from IconsDB (CC0 License)
- Built with ❤️ using SwiftUI

## Support

If you encounter any issues or have questions:

1. Check the [Issues](https://github.com/nikolafilip/WhatsAppAnalyzer/issues) page
2. Create a new issue with details about your problem
3. Include the WhatsApp export format and macOS version you're using

---

**Version**: 1.0 (MVP)  
**Last Updated**: January 2026
