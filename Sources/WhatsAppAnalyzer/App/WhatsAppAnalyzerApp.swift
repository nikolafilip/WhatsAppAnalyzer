import SwiftUI
import SwiftData

@main
struct WhatsAppAnalyzerApp: App {
    @State private var showingAbout = false
    
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Conversation.self,
            Message.self,
            Participant.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup("WhatsApp Analyzer") {
            ContentView()
                .frame(minWidth: 1000, minHeight: 700)
        }
        .modelContainer(sharedModelContainer)
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1200, height: 800)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About WhatsApp Analyzer") {
                    showingAbout = true
                }
            }
        }
        
        Window("About WhatsApp Analyzer", id: "about") {
            AboutView()
        }
        .defaultPosition(.center)
        .windowResizability(.contentSize)
    }
}