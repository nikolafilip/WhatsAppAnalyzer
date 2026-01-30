import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var conversations: [Conversation]
    @State private var selectedConversation: Conversation?
    @State private var showingImport = false
    
    var body: some View {
        NavigationSplitView {
            // Sidebar
            VStack(alignment: .leading, spacing: 0) {
                // Header
                HStack {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .foregroundColor(.blue)
                        .font(.title2)
                    Text("WhatsApp Analyzer")
                        .font(.title2)
                        .fontWeight(.bold)
                    Spacer()
                    Button(action: { showingImport = true }) {
                        Image(systemName: "plus")
                            .font(.title3)
                            .foregroundColor(.blue)
                    }
                    .buttonStyle(.borderless)
                    .help("Import new conversation")
                }
                .padding(.horizontal)
                .padding(.vertical, 12)
                
                Divider()
                
                // Navigation
                List(selection: $selectedConversation) {
                    Section("Import") {
                        NavigationLink(value: "import") {
                            Label("Import New", systemImage: "square.and.arrow.down")
                        }
                    }
                    
                    if !conversations.isEmpty {
                        Section("Conversations") {
                            ForEach(conversations) { conversation in
                                NavigationLink(value: conversation) {
                                    ConversationRow(conversation: conversation)
                                }
                            }
                        }
                    } else {
                        Section {
                            Text("No conversations imported")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                    }
                }
                .listStyle(.sidebar)
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 250, max: 300)
        } detail: {
            DetailView(selectedConversation: $selectedConversation, showingImport: $showingImport)
        }
        .sheet(isPresented: $showingImport) {
            ImportView()
        }
    }
}

struct ConversationRow: View {
    let conversation: Conversation
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(conversation.title)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                Text("\(conversation.messages.count) messages")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            HStack {
                Text("\(conversation.participants.count) participants")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Text(conversation.importDate, style: .relative)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

struct DetailView: View {
    @Binding var selectedConversation: Conversation?
    @Binding var showingImport: Bool
    
    var body: some View {
        Group {
            if let conversation = selectedConversation {
                TabView {
                    DashboardView()
                        .tabItem {
                            Label("Dashboard", systemImage: "chart.bar.fill")
                        }
                        .environment(\.selectedConversation, conversation)
                    
                    ActivityChartsView()
                        .tabItem {
                            Label("Activity", systemImage: "chart.line.uptrend.xyaxis")
                        }
                        .environment(\.selectedConversation, conversation)
                    
                    ParticipantsView()
                        .tabItem {
                            Label("Participants", systemImage: "person.2.fill")
                        }
                        .environment(\.selectedConversation, conversation)
                    
                    ExportView()
                        .tabItem {
                            Label("Export", systemImage: "square.and.arrow.up")
                        }
                        .environment(\.selectedConversation, conversation)
                }
            } else {
                WelcomeView(showingImport: $showingImport)
            }
        }
    }
}

struct WelcomeView: View {
    @Binding var showingImport: Bool
    
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)
            
            VStack(spacing: 12) {
                Text("Welcome to WhatsApp Analyzer")
                    .font(.title)
                    .fontWeight(.bold)
                
                Text("Import your WhatsApp chat exports to analyze conversations, view statistics, and discover insights.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            
            VStack(spacing: 16) {
                Button(action: { showingImport = true }) {
                    HStack {
                        Image(systemName: "square.and.arrow.down")
                        Text("Import Conversation")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.blue)
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
                
                Text("Supported formats: .txt, .zip")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.controlBackgroundColor))
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Conversation.self, Message.self, Participant.self], inMemory: true)
}

// Environment key for selected conversation
private struct SelectedConversationKey: EnvironmentKey {
    static let defaultValue: Conversation? = nil
}

extension EnvironmentValues {
    var selectedConversation: Conversation? {
        get { self[SelectedConversationKey.self] }
        set { self[SelectedConversationKey.self] = newValue }
    }
}