import SwiftUI
import SwiftData

struct ExportView: View {
    @Environment(\.selectedConversation) private var conversation
    @Environment(\.modelContext) private var modelContext
    @State private var exportService = ExportService()
    @State private var showingJSONExport = false
    @State private var showingPDFExport = false
    @State private var showingAnalyticsExport = false
    @State private var exportError: String?
    @State private var showingError = false
    @State private var showingSuccess = false
    @State private var isExporting = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Export Options Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Export Conversation Data")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("Choose format and content to export from \"\(conversation?.title ?? "No Conversation")\"")
                            .foregroundColor(.secondary)
                    }
                    .padding(.bottom, 8)
                    
                    if let conversation = conversation {
                        // Conversation Exports
                        ExportSection(title: "Conversation Data", description: "Export raw conversation data") {
                            VStack(spacing: 12) {
                                ExportButton(
                                    title: "Export as JSON",
                                    subtitle: "Machine-readable format with all message data",
                                    icon: "doc.text",
                                    isLoading: isExporting
                                ) {
                                    await exportConversationAsJSON(conversation)
                                }
                                
                                ExportButton(
                                    title: "Export as PDF",
                                    subtitle: "Human-readable document format",
                                    icon: "doc.pdf",
                                    isLoading: isExporting
                                ) {
                                    await exportConversationAsPDF(conversation)
                                }
                            }
                        }
                        
                        // Analytics Exports
                        ExportSection(title: "Analytics Report", description: "Export conversation statistics and insights") {
                            VStack(spacing: 12) {
                                ExportButton(
                                    title: "Export Analytics as JSON",
                                    subtitle: "Structured analytics data",
                                    icon: "chart.bar.doc.horizontal",
                                    isLoading: isExporting
                                ) {
                                    await exportAnalyticsAsJSON(conversation)
                                }
                                
                                ExportButton(
                                    title: "Export Analytics as PDF",
                                    subtitle: "Formatted analytics report",
                                    icon: "doc.text.image",
                                    isLoading: isExporting
                                ) {
                                    await exportAnalyticsAsPDF(conversation)
                                }
                            }
                        }
                    } else {
                        Text("Please select a conversation to export")
                            .foregroundColor(.secondary)
                            .font(.body)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 40)
                    }
                }
                .padding()
            }
            .navigationTitle("Export")
        }
        .alert("Export Error", isPresented: $showingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(exportError ?? "An unknown error occurred")
        }
        .alert("Export Successful", isPresented: $showingSuccess) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Your export has been saved successfully.")
        }
    }
    
    // MARK: - Export Methods
    
    private func exportConversationAsJSON(_ conversation: Conversation) async {
        await performExport {
            let data = try exportService.exportConversationToJSON(conversation)
            let fileName = "\(conversation.title.replacingOccurrences(of: " ", with: "_"))_Chat.json"
            try await saveFile(data: data, fileName: fileName)
        }
    }
    
    private func exportConversationAsPDF(_ conversation: Conversation) async {
        await performExport {
            let data = try exportService.exportConversationToPDF(conversation)
            let fileName = "\(conversation.title.replacingOccurrences(of: " ", with: "_"))_Chat.pdf"
            try await saveFile(data: data, fileName: fileName)
        }
    }
    
    private func exportAnalyticsAsJSON(_ conversation: Conversation) async {
        await performExport {
            let analyticsEngine = AnalyticsEngine()
            let analytics = analyticsEngine.calculateAnalytics(from: conversation)
            let data = try exportService.exportAnalyticsToJSON(analytics)
            let fileName = "\(conversation.title.replacingOccurrences(of: " ", with: "_"))_Analytics.json"
            try await saveFile(data: data, fileName: fileName)
        }
    }
    
    private func exportAnalyticsAsPDF(_ conversation: Conversation) async {
        await performExport {
            let analyticsEngine = AnalyticsEngine()
            let analytics = analyticsEngine.calculateAnalytics(from: conversation)
            let data = try exportService.exportAnalyticsToPDF(analytics, conversation: conversation)
            let fileName = "\(conversation.title.replacingOccurrences(of: " ", with: "_"))_Analytics.pdf"
            try await saveFile(data: data, fileName: fileName)
        }
    }
    
    private func performExport(operation: @escaping () async throws -> Void) async {
        isExporting = true
        defer { isExporting = false }
        
        do {
            try await operation()
            await MainActor.run {
                showingSuccess = true
            }
        } catch {
            await MainActor.run {
                exportError = error.localizedDescription
                showingError = true
            }
        }
    }
    
    private func saveFile(data: Data, fileName: String) async throws {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json, .pdf]
        panel.nameFieldStringValue = fileName
        panel.directoryURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        
        let response = await panel.begin()
        
        if response == .OK, let url = panel.url {
            try data.write(to: url)
        } else {
            throw ExportError.userCancelled
        }
    }
}

// MARK: - Supporting Views

struct ExportSection<Content: View>: View {
    let title: String
    let description: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            VStack(spacing: 8) {
                content
            }
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct ExportButton: View {
    let title: String
    let subtitle: String
    let icon: String
    let isLoading: Bool
    let action: () async -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: {
            Task {
                await action()
            }
        }) {
            HStack(spacing: 16) {
                Group {
                    if isLoading {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: icon)
                            .font(.title2)
                            .foregroundColor(.blue)
                            .frame(width: 32, height: 32)
                    }
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.tertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(isHovered ? Color(.controlBackgroundColor) : Color.clear)
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - Error Types

enum ExportError: LocalizedError {
    case userCancelled
    case noConversationSelected
    case exportFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .userCancelled:
            return "Export was cancelled by the user."
        case .noConversationSelected:
            return "No conversation is selected for export."
        case .exportFailed(let reason):
            return "Export failed: \(reason)"
        }
    }
}

#Preview {
    let container = ModelContainer(for: [Conversation.self, Message.self, Participant.self], inMemory: true)
    
    // Create sample conversation for preview
    let sampleConversation = Conversation(title: "Sample Chat")
    
    return ExportView()
        .modelContainer(container)
        .environment(\.selectedConversation, sampleConversation)
}