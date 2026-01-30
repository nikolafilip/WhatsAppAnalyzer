import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ImportView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = ImportViewModel()
    @State private var isDragging = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.xl) {
                // Header
                VStack(spacing: AppSpacing.md) {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 48))
                        .foregroundColor(AppColors.primary)
                    
                    Text("Import Conversation")
                        .font(AppFonts.largeTitle)
                    
                    Text("Select a WhatsApp export file to analyze")
                        .font(AppFonts.subheadline)
                        .foregroundColor(AppColors.secondaryText)
                }
                
                // Content based on state
                contentView
                    .frame(maxWidth: 500, minHeight: 250)
                
                // Supported formats info
                VStack(spacing: AppSpacing.xs) {
                    Text("Supported formats:")
                        .font(AppFonts.caption)
                        .foregroundColor(AppColors.secondaryText)
                    
                    HStack(spacing: AppSpacing.md) {
                        FormatBadge(format: "TXT", description: "WhatsApp text export")
                        FormatBadge(format: "ZIP", description: "Zipped chat export")
                    }
                }
                
                // Cancel button
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                .padding(.top, AppSpacing.lg)
            }
            .padding(AppSpacing.xl)
            .frame(maxWidth: .infinity)
        }
        .frame(minWidth: 600, minHeight: 600)
        .background(AppColors.background)
        .alert("Import Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage)
        }
        .alert("Import Successful", isPresented: $viewModel.showSuccess) {
            Button("OK") {
                dismiss()
            }
        } message: {
            Text("Conversation imported successfully!")
        }
    }
    
    @ViewBuilder
    private var contentView: some View {
        switch viewModel.importState {
        case .idle:
            idleView
        case .importing:
            importingView
        case .success(let conversation):
            successView(conversation)
        case .error(let error):
            errorView(error)
        }
    }
    
    private var idleView: some View {
        VStack(spacing: AppSpacing.lg) {
            // Drop zone
            Button(action: { viewModel.showFilePicker() }) {
                VStack(spacing: AppSpacing.md) {
                    Image(systemName: isDragging ? "arrow.down.circle.fill" : "doc.badge.arrow.up")
                        .font(.system(size: 40))
                        .foregroundColor(isDragging ? AppColors.success : AppColors.primary)
                    
                    Text(isDragging ? "Drop file here" : "Click to select file")
                        .font(AppFonts.headline)
                        .foregroundColor(isDragging ? AppColors.success : AppColors.primaryText)
                    
                    Text("or drag and drop")
                        .font(AppFonts.caption)
                        .foregroundColor(AppColors.secondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(AppSpacing.xl)
                .background(
                    RoundedRectangle(cornerRadius: AppCornerRadius.large)
                        .stroke(isDragging ? AppColors.success : AppColors.primary, 
                                style: isDragging ? StrokeStyle(lineWidth: 3) : StrokeStyle(lineWidth: 2, dash: [10]))
                        .background(isDragging ? AppColors.success.opacity(0.05) : AppColors.cardBackground)
                )
            }
            .buttonStyle(.plain)
            .fileImporter(
                isPresented: $viewModel.showingFilePicker,
                allowedContentTypes: [UTType.plainText, UTType.zip],
                allowsMultipleSelection: false
            ) { result in
                handleFileSelection(result)
            }
            .onDrop(of: [UTType.plainText, UTType.zip], isTargeted: $isDragging) { providers in
                handleDrop(providers: providers)
                return true
            }
        }
    }
    
    private var importingView: some View {
        VStack(spacing: AppSpacing.lg) {
            ProgressView()
                .scaleEffect(1.5)
                .progressViewStyle(CircularProgressViewStyle(tint: AppColors.primary))
            
            Text("Importing conversation...")
                .font(AppFonts.headline)
                .foregroundColor(AppColors.primaryText)
            
            Text(viewModel.importProgress)
                .font(AppFonts.caption)
                .foregroundColor(AppColors.secondaryText)
            
            // Progress bar
            VStack(spacing: AppSpacing.xs) {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(AppColors.secondaryBackground)
                            .frame(height: 8)
                            .cornerRadius(4)
                        
                        Rectangle()
                            .fill(AppColors.primary)
                            .frame(width: geometry.size.width * viewModel.progressPercentage, height: 8)
                            .cornerRadius(4)
                            .animation(.easeInOut(duration: 0.3), value: viewModel.progressPercentage)
                    }
                }
                .frame(height: 8)
                
                Text("\(Int(viewModel.progressPercentage * 100))%")
                    .font(AppFonts.caption)
                    .foregroundColor(AppColors.secondaryText)
            }
            .frame(maxWidth: 300)
        }
    }
    
    private func successView(_ conversation: Conversation) -> some View {
        VStack(spacing: AppSpacing.lg) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 48))
                .foregroundColor(AppColors.success)
            
            Text("Import Complete!")
                .font(AppFonts.title)
                .foregroundColor(AppColors.primaryText)
            
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                InfoRow(label: "Title", value: conversation.title)
                InfoRow(label: "Messages", value: "\(conversation.messages.count)")
                InfoRow(label: "Participants", value: "\(conversation.participants.count)")
            }
            .padding()
            .background(AppColors.secondaryBackground)
            .cornerRadius(AppCornerRadius.medium)
            
            Button("Done") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.primary)
        }
    }
    
    private func errorView(_ error: Error) -> some View {
        VStack(spacing: AppSpacing.lg) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48))
                .foregroundColor(AppColors.error)
            
            Text("Import Failed")
                .font(AppFonts.title)
                .foregroundColor(AppColors.primaryText)
            
            Text(error.localizedDescription)
                .font(AppFonts.body)
                .foregroundColor(AppColors.secondaryText)
                .multilineTextAlignment(.center)
            
            Button("Try Again") {
                viewModel.reset()
            }
            .buttonStyle(.bordered)
            .tint(AppColors.primary)
        }
    }
    
    private func handleFileSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else {
                viewModel.showError(message: "No file selected")
                return
            }
            
            Task {
                await viewModel.importFile(from: url, modelContext: modelContext)
            }
            
        case .failure(let error):
            viewModel.showError(message: error.localizedDescription)
        }
    }
    
    private func handleDrop(providers: [NSItemProvider]) {
        for provider in providers {
            provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { item, error in
                if let url = item as? URL {
                    Task { @MainActor in
                        await viewModel.importFile(from: url, modelContext: modelContext)
                    }
                    return
                }
            }
            
            provider.loadItem(forTypeIdentifier: UTType.zip.identifier, options: nil) { item, error in
                if let url = item as? URL {
                    Task { @MainActor in
                        await viewModel.importFile(from: url, modelContext: modelContext)
                    }
                    return
                }
            }
            
            // Try loading as file URL
            _ = provider.loadObject(ofClass: URL.self) { url, error in
                if let url = url {
                    let ext = url.pathExtension.lowercased()
                    if ext == "txt" || ext == "zip" {
                        Task { @MainActor in
                            await viewModel.importFile(from: url, modelContext: modelContext)
                        }
                    }
                }
            }
        }
    }
}

struct FormatBadge: View {
    let format: String
    let description: String
    
    var body: some View {
        HStack(spacing: AppSpacing.xs) {
            Text(format)
                .font(.caption.weight(.bold))
                .foregroundColor(.white)
                .padding(.horizontal, AppSpacing.sm)
                .padding(.vertical, 2)
                .background(AppColors.primary)
                .cornerRadius(AppCornerRadius.small)
            
            Text(description)
                .font(AppFonts.caption)
                .foregroundColor(AppColors.secondaryText)
        }
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(AppFonts.subheadline)
                .foregroundColor(AppColors.secondaryText)
            Spacer()
            Text(value)
                .font(AppFonts.subheadline.weight(.medium))
                .foregroundColor(AppColors.primaryText)
        }
    }
}

@MainActor
class ImportViewModel: ObservableObject {
    @Published var importState: ImportState = .idle
    @Published var showingFilePicker = false
    @Published var showError = false
    @Published var showSuccess = false
    @Published var errorMessage = ""
    @Published var importProgress = ""
    @Published var progressPercentage: Double = 0.0
    
    enum ImportState {
        case idle
        case importing
        case success(Conversation)
        case error(Error)
    }
    
    func showFilePicker() {
        showingFilePicker = true
    }
    
    func reset() {
        importState = .idle
        importProgress = ""
        progressPercentage = 0.0
    }
    
    func showError(message: String) {
        errorMessage = message
        showError = true
        importState = .error(ImportService.ImportError.parseError(message))
    }
    
    func importFile(from url: URL, modelContext: ModelContext) async {
        importState = .importing
        importProgress = "Starting import..."
        progressPercentage = 0.0
        
        // Create import service locally to avoid sending self across isolation boundaries
        let importService = ImportService()
        
        // Set up progress handler
        importService.setProgressHandler { [weak self] message, percentage in
            Task { @MainActor in
                self?.importProgress = message
                self?.progressPercentage = percentage
            }
        }
        
        do {
            let parsedData = try await importService.importFile(from: url)
            
            importProgress = "Creating conversation objects..."
            progressPercentage = 0.9
            
            // Create the conversation in the model context
            let conversation = parsedData.createConversation(in: modelContext)
            
            importProgress = "Complete!"
            progressPercentage = 1.0
            
            importState = .success(conversation)
            showSuccess = true
            
        } catch let error as ImportService.ImportError {
            importState = .error(error)
            errorMessage = error.localizedDescription
            showError = true
        } catch {
            importState = .error(error)
            errorMessage = "Unexpected error: \(error.localizedDescription)"
            showError = true
        }
    }
}

#Preview {
    ImportView()
        .modelContainer(for: [Conversation.self, Message.self, Participant.self], inMemory: true)
}
