import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var conversations: [Conversation]
    @State private var selectedConversation: Conversation?
    @State private var showingImport = false
    @State private var conversationToDelete: Conversation?
    @State private var showingDeleteConfirmation = false
    
    var body: some View {
        NavigationSplitView {
            // Sidebar
            VStack(alignment: .leading, spacing: 0) {
                // Header
                HStack {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .foregroundColor(AppColors.primary)
                        .font(AppFonts.title)
                    Text("WhatsApp Analyzer")
                        .font(AppFonts.title)
                        .fontWeight(.bold)
                    Spacer()
                    Button(action: { showingImport = true }) {
                        Image(systemName: "plus")
                            .font(.title3)
                            .foregroundColor(AppColors.primary)
                    }
                    .buttonStyle(.borderless)
                    .help("Import new conversation")
                }
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, AppSpacing.sm)
                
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
                                .contextMenu {
                                    Button(role: .destructive) {
                                        conversationToDelete = conversation
                                        showingDeleteConfirmation = true
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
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
            .navigationSplitViewColumnWidth(min: AppMetrics.sidebarWidth - 80, ideal: AppMetrics.sidebarWidth - 30, max: AppMetrics.sidebarWidth + 20)
        } detail: {
            DetailView(selectedConversation: $selectedConversation, showingImport: $showingImport)
        }
        .sheet(isPresented: $showingImport) {
            ImportView()
        }
        .alert("Delete Conversation?", isPresented: $showingDeleteConfirmation, presenting: conversationToDelete) { conversation in
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteConversation(conversation)
            }
        } message: { conversation in
            Text("Are you sure you want to delete '\(conversation.title)'? This action cannot be undone and will remove all \(conversation.messages.count) messages.")
        }
    }
    
    private func deleteConversation(_ conversation: Conversation) {
        modelContext.delete(conversation)
        if selectedConversation?.id == conversation.id {
            selectedConversation = nil
        }
    }
}

struct ConversationRow: View {
    let conversation: Conversation
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(conversation.title)
                    .font(AppFonts.headline)
                    .lineLimit(1)
                Spacer()
                Text("\(conversation.messages.count) messages")
                    .font(AppFonts.caption)
                    .foregroundColor(AppColors.secondaryText)
            }
            
            HStack {
                Text("\(conversation.participants.count) participants")
                    .font(AppFonts.caption)
                    .foregroundColor(AppColors.secondaryText)
                Spacer()
                Text(conversation.importDate, style: .relative)
                    .font(AppFonts.footnote)
                    .foregroundColor(AppColors.secondaryText)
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
                    
                    MessagesView()
                        .tabItem {
                            Label("Messages", systemImage: "message.fill")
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
                    
                    MediaViewer()
                        .tabItem {
                            Label("Media", systemImage: "photo.on.rectangle")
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
        VStack(spacing: AppSpacing.xl) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 60))
                .foregroundColor(AppColors.primary)
            
            VStack(spacing: AppSpacing.sm) {
                SectionHeader(
                    title: "Welcome to WhatsApp Analyzer",
                    subtitle: "Import your WhatsApp chat exports to analyze conversations, view statistics, and discover insights."
                )
            }
            
            VStack(spacing: AppSpacing.md) {
                PrimaryButton(
                    title: "Import Conversation",
                    action: { showingImport = true },
                    icon: "square.and.arrow.down"
                )
                
                Text("Supported formats: .txt, .zip")
                    .font(AppFonts.caption)
                    .foregroundColor(AppColors.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Conversation.self, Message.self, Participant.self], inMemory: true)
}

// Environment key for selected conversation
private struct SelectedConversationKey: EnvironmentKey {
    nonisolated(unsafe) static let defaultValue: Conversation? = nil
}

extension EnvironmentValues {
    var selectedConversation: Conversation? {
        get { self[SelectedConversationKey.self] }
        set { self[SelectedConversationKey.self] = newValue }
    }
}