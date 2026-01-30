import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var conversations: [Conversation]
    @State private var selectedConversation: Conversation?
    @State private var selectedMenuItem: String?
    @State private var showingImport = false
    @State private var conversationToDelete: Conversation?
    @State private var showingDeleteConfirmation = false
    
    var body: some View {
        NavigationSplitView {
            SidebarView(
                conversations: conversations,
                selectedConversation: $selectedConversation,
                selectedMenuItem: $selectedMenuItem,
                showingImport: $showingImport,
                conversationToDelete: $conversationToDelete,
                showingDeleteConfirmation: $showingDeleteConfirmation,
                onDelete: deleteConversation
            )
        } detail: {
            DetailView(
                conversations: conversations,
                selectedConversation: selectedConversation,
                selectedMenuItem: selectedMenuItem,
                showingImport: $showingImport
            )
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
        if selectedConversation?.persistentModelID == conversation.persistentModelID {
            selectedConversation = nil
        }
    }
}

struct SidebarView: View {
    let conversations: [Conversation]
    @Binding var selectedConversation: Conversation?
    @Binding var selectedMenuItem: String?
    @Binding var showingImport: Bool
    @Binding var conversationToDelete: Conversation?
    @Binding var showingDeleteConfirmation: Bool
    let onDelete: (Conversation) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HeaderView(showingImport: $showingImport)
            
            Divider()
            
            NavigationList(
                conversations: conversations,
                selectedConversation: $selectedConversation,
                selectedMenuItem: $selectedMenuItem,
                conversationToDelete: $conversationToDelete,
                showingDeleteConfirmation: $showingDeleteConfirmation
            )
        }
        .navigationSplitViewColumnWidth(min: AppMetrics.sidebarWidth - 80, ideal: AppMetrics.sidebarWidth - 30, max: AppMetrics.sidebarWidth + 20)
    }
}

struct HeaderView: View {
    @Binding var showingImport: Bool
    
    var body: some View {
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
    }
}

struct NavigationList: View {
    let conversations: [Conversation]
    @Binding var selectedConversation: Conversation?
    @Binding var selectedMenuItem: String?
    @Binding var conversationToDelete: Conversation?
    @Binding var showingDeleteConfirmation: Bool
    
    var body: some View {
        List {
            Section("Import") {
                Button(action: {
                    selectedMenuItem = "import"
                    selectedConversation = nil
                }) {
                    Label("Import New", systemImage: "square.and.arrow.down")
                }
                .buttonStyle(.plain)
            }
            
            if !conversations.isEmpty {
                Section("Conversations") {
                    ForEach(conversations) { conversation in
                        ConversationNavigationLink(
                            conversation: conversation,
                            selectedConversation: $selectedConversation,
                            selectedMenuItem: $selectedMenuItem,
                            conversationToDelete: $conversationToDelete,
                            showingDeleteConfirmation: $showingDeleteConfirmation
                        )
                    }
                }
            } else {
                Section {
                    Text("No conversations imported")
                        .foregroundColor(.secondary)
                        .font(.caption)
                }
            }
            
            Section("Diagnostics") {
                Button(action: {
                    selectedMenuItem = "diagnostics"
                    selectedConversation = nil
                }) {
                    Label("Connection Test", systemImage: "stethoscope")
                }
                .buttonStyle(.plain)
                
                Button(action: {
                    selectedMenuItem = "simpletest"
                    selectedConversation = nil
                }) {
                    Label("Simple WS Test", systemImage: "antenna.radiowaves.left.and.right")
                }
                .buttonStyle(.plain)

                Button(action: {
                    selectedMenuItem = "delegatetest"
                    selectedConversation = nil
                }) {
                    Label("Delegate Test", systemImage: "antenna.radiowaves.left.and.right.circle")
                }
                .buttonStyle(.plain)

                Button(action: {
                    selectedMenuItem = "stability"
                    selectedConversation = nil
                }) {
                    Label("Stability Test", systemImage: "network")
                }
                .buttonStyle(.plain)

                Button(action: {
                    selectedMenuItem = "whatsappweb"
                    selectedConversation = nil
                }) {
                    Label("WhatsApp Web", systemImage: "qrcode")
                }
                .buttonStyle(.plain)
            }
            
            Section("Real-time Sync") {
            }
        }
        .listStyle(.sidebar)
    }
}

struct ConversationNavigationLink: View {
    let conversation: Conversation
    @Binding var selectedConversation: Conversation?
    @Binding var selectedMenuItem: String?
    @Binding var conversationToDelete: Conversation?
    @Binding var showingDeleteConfirmation: Bool
    
    var body: some View {
        Button(action: {
            selectedConversation = conversation
            selectedMenuItem = nil
        }) {
            ConversationRow(conversation: conversation)
        }
        .buttonStyle(.plain)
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
    let conversations: [Conversation]
    let selectedConversation: Conversation?
    let selectedMenuItem: String?
    @Binding var showingImport: Bool
    
    var body: some View {
        Group {
            if selectedMenuItem == "diagnostics" {
                ConnectionDiagnosticsView()
            } else if selectedMenuItem == "simpletest" {
                SimpleWebSocketTestView()
            } else if selectedMenuItem == "delegatetest" {
                DelegateWebSocketTestView()
            } else if selectedMenuItem == "stability" {
                ConnectionStabilityTestView()
            } else if selectedMenuItem == "whatsappweb" {
                WhatsAppWebAuthView()
            } else if let conversation = selectedConversation {
                ConversationTabView(conversation: conversation)
            } else {
                WelcomeView(showingImport: $showingImport)
            }
        }
    }
}

struct ConversationTabView: View {
    let conversation: Conversation
    
    var body: some View {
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
