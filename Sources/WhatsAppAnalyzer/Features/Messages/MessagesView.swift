import SwiftUI
import SwiftData

struct MessagesView: View {
    @Environment(\.selectedConversation) var selectedConversation
    @State private var searchText: String = ""
    @State private var messages: [Message] = []
    
    var filteredMessages: [Message] {
        if searchText.isEmpty {
            return messages
        } else {
            return messages.filter { message in
                message.content.localizedCaseInsensitiveContains(searchText) ||
                message.sender.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    var groupedMessages: [(date: Date, messages: [Message])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: filteredMessages) { message in
            calendar.startOfDay(for: message.timestamp)
        }
        return grouped.sorted { $0.key < $1.key }.map { (date: $0.key, messages: $0.value.sorted { $0.timestamp < $1.timestamp }) }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search messages...", text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
            .background(Color(.controlBackgroundColor))
            .cornerRadius(AppCornerRadius.medium)
            .padding(.horizontal, AppSpacing.md)
            .padding(.top, AppSpacing.md)
            
            Divider()
                .padding(.top, AppSpacing.md)
            
            // Messages List
            if let conversation = selectedConversation {
                if messages.isEmpty {
                    EmptyMessagesView()
                } else if filteredMessages.isEmpty {
                    NoSearchResultsView()
                } else {
                    ScrollView {
                        ScrollViewReader { proxy in
                            LazyVStack(spacing: AppSpacing.md, pinnedViews: [.sectionHeaders]) {
                                ForEach(groupedMessages, id: \.date) { group in
                                    Section {
                                        ForEach(group.messages) { message in
                                            MessageBubble(message: message, isCurrentUser: isCurrentUser(message.sender, in: conversation))
                                                .id(message.id)
                                        }
                                    } header: {
                                        DateHeader(date: group.date)
                                    }
                                }
                            }
                            .padding(.horizontal, AppSpacing.md)
                            .padding(.vertical, AppSpacing.sm)
                        }
                    }
                }
            } else {
                EmptyMessagesView()
            }
        }
        .navigationTitle("Messages")
        .onAppear {
            loadMessages()
        }
        .onChange(of: selectedConversation) { _, _ in
            loadMessages()
        }
    }
    
    private func loadMessages() {
        if let conversation = selectedConversation {
            messages = conversation.messages.sorted { $0.timestamp < $1.timestamp }
        } else {
            messages = []
        }
    }
    
    private func isCurrentUser(_ sender: String, in conversation: Conversation) -> Bool {
        // Heuristic: if sender matches "You" or if it's the first participant (often the current user in exports)
        // This is a simplified approach - in a real app, you'd store the current user separately
        return sender == "You" || conversation.participants.first?.name == sender
    }
}

struct DateHeader: View {
    let date: Date
    
    var body: some View {
        Text(date.formatted(date: .long, time: .omitted))
            .font(.caption)
            .fontWeight(.medium)
            .foregroundColor(.secondary)
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.xs)
            .background(Color(.controlBackgroundColor).opacity(0.8))
            .cornerRadius(AppCornerRadius.small)
            .padding(.vertical, AppSpacing.sm)
    }
}

struct MessageBubble: View {
    let message: Message
    let isCurrentUser: Bool
    
    var body: some View {
        HStack {
            if isCurrentUser {
                Spacer()
            }
            
            VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 4) {
                // Sender name
                if !isCurrentUser {
                    Text(message.sender)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(AppColors.primary)
                }
                
                // Message content
                if message.messageType == .media || isMediaMessage(message.content) {
                    MediaMessageView(content: message.content)
                } else if message.messageType == .deleted {
                    DeletedMessageView()
                } else if message.messageType == .system {
                    SystemMessageView(content: message.content)
                } else {
                    Text(message.content)
                        .font(.body)
                        .foregroundColor(isCurrentUser ? .white : .primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                
                // Timestamp
                Text(message.timestamp.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundColor(isCurrentUser ? .white.opacity(0.8) : .secondary)
                    .padding(.top, 2)
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
            .background(
                isCurrentUser
                ? AppColors.primary
                : Color(.controlBackgroundColor)
            )
            .cornerRadius(AppCornerRadius.large)
            .frame(maxWidth: 400, alignment: isCurrentUser ? .trailing : .leading)
            
            if !isCurrentUser {
                Spacer()
            }
        }
    }
    
    private func isMediaMessage(_ content: String) -> Bool {
        let mediaIndicators = ["image omitted", "video omitted", "audio omitted", "sticker omitted", "document omitted", "GIF omitted", "photo omitted"]
        return mediaIndicators.contains { content.lowercased().contains($0) }
    }
}

struct MediaMessageView: View {
    let content: String
    
    var mediaType: String {
        if content.lowercased().contains("image") || content.lowercased().contains("photo") {
            return "photo"
        } else if content.lowercased().contains("video") {
            return "video"
        } else if content.lowercased().contains("audio") {
            return "waveform"
        } else if content.lowercased().contains("sticker") {
            return "face.smiling"
        } else if content.lowercased().contains("document") || content.lowercased().contains("file") {
            return "doc.text"
        } else if content.lowercased().contains("gif") {
            return "gif"
        }
        return "photo"
    }
    
    var mediaLabel: String {
        if content.lowercased().contains("image") || content.lowercased().contains("photo") {
            return "Image"
        } else if content.lowercased().contains("video") {
            return "Video"
        } else if content.lowercased().contains("audio") {
            return "Audio"
        } else if content.lowercased().contains("sticker") {
            return "Sticker"
        } else if content.lowercased().contains("document") || content.lowercased().contains("file") {
            return "Document"
        } else if content.lowercased().contains("gif") {
            return "GIF"
        }
        return "Media"
    }
    
    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: mediaType)
                .font(.title3)
            Text(mediaLabel)
                .font(.body)
        }
        .foregroundColor(.secondary)
        .padding(.vertical, AppSpacing.xs)
    }
}

struct DeletedMessageView: View {
    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: "trash")
                .font(.caption)
            Text("This message was deleted")
                .font(.body)
                .italic()
        }
        .foregroundColor(.secondary)
    }
}

struct SystemMessageView: View {
    let content: String
    
    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: "info.circle")
                .font(.caption)
            Text(content)
                .font(.caption)
        }
        .foregroundColor(.secondary)
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.xs)
        .background(Color(.controlBackgroundColor))
        .cornerRadius(AppCornerRadius.small)
    }
}

struct EmptyMessagesView: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "message.fill")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            VStack(spacing: 8) {
                Text("No Messages")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Select a conversation to view messages")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct NoSearchResultsView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
            
            Text("No Results Found")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Try adjusting your search")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    MessagesView()
        .environment(\.selectedConversation, nil)
}
