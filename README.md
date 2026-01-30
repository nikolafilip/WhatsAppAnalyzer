# WhatsApp Analyzer - MVP Complete

A native macOS application that analyzes WhatsApp conversation exports and displays interactive dashboards.

## Features

- **Import**: Support for WhatsApp TXT and ZIP exports
- **Dashboard**: Overview statistics (messages, participants, date range)
- **Analytics**: Activity charts, participant statistics, emoji usage
- **Export**: Save analytics as JSON or PDF reports
- **Privacy**: All processing happens locally on your Mac

## Requirements

- macOS 13.0 (Ventura) or later
- WhatsApp chat export (TXT or ZIP format)

## Installation

1. Download the latest release
2. Move WhatsAppAnalyzer.app to your Applications folder
3. Launch the app

## Usage

1. Export your WhatsApp chat:
   - Open WhatsApp → Chat → More → Export Chat
   - Choose "Without Media" (faster) or "Include Media" (ZIP)
   - Save the file to your Mac

2. Import into WhatsApp Analyzer:
   - Click "Import" button
   - Select your .txt or .zip file
   - View your analytics dashboard

## Development

This project was developed using **Ralph Wiggum** autonomous development.

See `RALPH_README.md` for development details.

## Project Structure

```
WhatsAppAnalyzer/
├── App/                  # App entry point
├── Core/
│   ├── Models/          # SwiftData models
│   └── Services/        # Parser, Analytics, Import
├── Features/            # UI features
└── UI/                  # Shared components
```

## License

MIT License - See LICENSE file

## Privacy

This app processes all data locally. No conversation data is sent to any server.
