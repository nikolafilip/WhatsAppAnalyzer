import SwiftUI
import QuickLook
import AVFoundation

struct MediaViewer: View {
    @Environment(\.selectedConversation) var selectedConversation
    @State private var mediaFiles: [MediaFile] = []
    @State private var searchText: String = ""
    @State private var selectedFilter: MediaFilter = .all
    @State private var previewURL: URL?
    
    enum MediaFilter: String, CaseIterable {
        case all = "All"
        case images = "Images"
        case videos = "Videos"
    }
    
    var filteredMedia: [MediaFile] {
        var filtered = mediaFiles
        
        // Apply type filter
        switch selectedFilter {
        case .all:
            break
        case .images:
            filtered = filtered.filter { $0.type == .image }
        case .videos:
            filtered = filtered.filter { $0.type == .video }
        }
        
        // Apply search filter
        if !searchText.isEmpty {
            filtered = filtered.filter {
                $0.name.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return filtered
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with search and filter
            VStack(spacing: AppSpacing.md) {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Search media...", text: $searchText)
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
                
                // Filter picker
                Picker("Filter", selection: $selectedFilter) {
                    ForEach(MediaFilter.allCases, id: \.self) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.top, AppSpacing.md)
            
            Divider()
                .padding(.top, AppSpacing.md)
            
            // Content
            if selectedConversation != nil {
                if mediaFiles.isEmpty {
                    EmptyMediaView()
                } else if filteredMedia.isEmpty {
                    MediaNoSearchResultsView()
                } else {
                    ScrollView {
                        LazyVGrid(
                            columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible()),
                                GridItem(.flexible())
                            ],
                            spacing: AppSpacing.md
                        ) {
                            ForEach(filteredMedia) { media in
                                MediaThumbnail(media: media) {
                                    previewURL = media.url
                                }
                            }
                        }
                        .padding(AppSpacing.md)
                    }
                }
            } else {
                EmptyMediaView()
            }
        }
        .navigationTitle("Media")
        .onAppear {
            loadMedia()
        }
        .onChange(of: selectedConversation) { _, _ in
            loadMedia()
        }
        .quickLookPreview($previewURL)
    }
    
    private func loadMedia() {
        guard let conversation = selectedConversation else {
            print("MediaViewer: No conversation selected")
            mediaFiles = []
            return
        }
        
        guard let mediaPath = conversation.mediaFolderPath else {
            print("MediaViewer: Conversation has no mediaFolderPath")
            mediaFiles = []
            return
        }
        
        print("MediaViewer: Loading media from path: \(mediaPath)")
        
        let mediaURL = URL(fileURLWithPath: mediaPath)
        guard FileManager.default.fileExists(atPath: mediaPath) else {
            print("MediaViewer: Media folder does not exist at path: \(mediaPath)")
            mediaFiles = []
            return
        }
        
        do {
            let files = try FileManager.default.contentsOfDirectory(
                at: mediaURL,
                includingPropertiesForKeys: [.fileSizeKey, .creationDateKey]
            )
            
            print("MediaViewer: Found \(files.count) files in media folder")
            
            mediaFiles = files.compactMap { url -> MediaFile? in
                let ext = url.pathExtension.lowercased()
                let type: MediaFile.MediaType
                
                if ["jpg", "jpeg", "png", "gif", "webp", "heic", "heif"].contains(ext) {
                    type = .image
                } else if ["mp4", "mov", "m4v", "avi"].contains(ext) {
                    type = .video
                } else {
                    print("MediaViewer: Skipping file with unsupported extension: \(url.lastPathComponent)")
                    return nil
                }
                
                let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
                let size = attributes?[.size] as? Int64 ?? 0
                
                print("MediaViewer: Added media file: \(url.lastPathComponent) (\(ext), \(size) bytes)")
                
                return MediaFile(
                    url: url,
                    name: url.lastPathComponent,
                    type: type,
                    size: size
                )
            }
            .sorted { $0.name < $1.name }
            
            print("MediaViewer: Successfully loaded \(mediaFiles.count) media files")
            
        } catch {
            print("MediaViewer: Error loading media files: \(error)")
            mediaFiles = []
        }
    }
}

struct MediaFile: Identifiable {
    let id = UUID()
    let url: URL
    let name: String
    let type: MediaType
    let size: Int64
    
    enum MediaType {
        case image
        case video
    }
    
    var formattedSize: String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: size)
    }
}

struct MediaThumbnail: View {
    let media: MediaFile
    let onTap: () -> Void
    
    @State private var thumbnailImage: NSImage?
    @State private var isHovered = false
    
    var body: some View {
        VStack(spacing: AppSpacing.sm) {
            // Thumbnail
            ZStack {
                RoundedRectangle(cornerRadius: AppCornerRadius.medium)
                    .fill(Color(.controlBackgroundColor))
                
                if let image = thumbnailImage {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .clipShape(RoundedRectangle(cornerRadius: AppCornerRadius.medium))
                } else {
                    VStack(spacing: AppSpacing.sm) {
                        Image(systemName: media.type == .image ? "photo" : "video.fill")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary)
                        
                        if media.type == .video {
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 24))
                                .foregroundColor(AppColors.primary)
                        }
                    }
                }
            }
            .frame(height: 120)
            .overlay(
                RoundedRectangle(cornerRadius: AppCornerRadius.medium)
                    .stroke(isHovered ? AppColors.primary : Color.clear, lineWidth: 2)
            )
            
            // File info
            VStack(spacing: 2) {
                Text(media.name)
                    .font(.caption)
                    .lineLimit(1)
                    .truncationMode(.middle)
                
                Text(media.formattedSize)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .onAppear {
            loadThumbnail()
        }
        .onTapGesture {
            onTap()
        }
        .onHover { hovering in
            isHovered = hovering
        }
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isHovered)
    }
    
    private func loadThumbnail() {
        if media.type == .image {
            thumbnailImage = NSImage(contentsOf: media.url)
        } else {
            // For videos, try to generate a thumbnail
            let asset = AVAsset(url: media.url)
            let imageGenerator = AVAssetImageGenerator(asset: asset)
            imageGenerator.appliesPreferredTrackTransform = true
            
            do {
                let cgImage = try imageGenerator.copyCGImage(at: CMTimeMake(value: 0, timescale: 1), actualTime: nil)
                thumbnailImage = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
            } catch {
                // Fallback to video icon
            }
        }
    }
}

struct EmptyMediaView: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            VStack(spacing: 8) {
                Text("No Media Found")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("This conversation has no media files.\nMedia files are only available when importing from a ZIP export that contains the WhatsApp Media folder.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct MediaNoSearchResultsView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
            
            Text("No Results Found")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Try adjusting your search or filter")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    MediaViewer()
        .environment(\.selectedConversation, nil)
}
