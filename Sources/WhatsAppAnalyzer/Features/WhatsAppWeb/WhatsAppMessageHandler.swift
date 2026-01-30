import Foundation
import CryptoKit

/// Handles WhatsApp Web message processing and state management
final class WhatsAppMessageHandler {
    
    // MARK: - Properties
    
    private let parser = WhatsAppMessageParser()
    
    var onMessageReceived: ((WhatsAppProtobuf.WebMessageInfo) -> Void)?
    var onHistoryChunk: ((WhatsAppProtobuf.HistorySync) -> Void)?
    var onPresenceUpdate: ((PresenceUpdate) -> Void)?
    var onConnectionStatus: ((ConnectionStatus) -> Void)?
    
    struct PresenceUpdate {
        let jid: String
        let isOnline: Bool
        let lastSeen: Date?
    }
    
    struct ConnectionStatus {
        let isConnected: Bool
        let isAuthenticated: Bool
        let batteryLevel: Int?
        let isCharging: Bool?
    }
    
    // MARK: - Message Processing
    
    /// Process incoming binary message
    func processMessage(data: Data) {
        // First byte typically indicates message type/tag
        guard !data.isEmpty else { return }
        
        let tag = data[0]
        let payload = data.count > 1 ? data.subdata(in: 1..<data.count) : Data()
        
        switch tag {
        case 0x01: // Message receipt
            handleMessageReceipt(payload)
        case 0x02: // Chat message
            handleChatMessage(payload)
        case 0x03: // History sync
            handleHistorySync(payload)
        case 0x04: // Presence update
            handlePresenceUpdate(payload)
        case 0x05: // Connection status
            handleConnectionStatus(payload)
        case 0x06: // Media download ready
            handleMediaReady(payload)
        default:
            handleUnknownTag(tag, payload: payload)
        }
    }
    
    // MARK: - Handlers
    
    private func handleChatMessage(_ data: Data) {
        do {
            let message = try parser.parseMessage(data: data)
            onMessageReceived?(message)
        } catch {
            print("Failed to parse message: \(error)")
        }
    }
    
    private func handleHistorySync(_ data: Data) {
        // Parse history sync chunk
        // This contains batches of historical messages
        do {
            // TODO: Parse HistorySync structure
            // For now, just notify that we received a chunk
            let chunk = WhatsAppProtobuf.HistorySync(
                syncType: .initial,
                conversations: [],
                chunkOrder: 0,
                progress: 0
            )
            onHistoryChunk?(chunk)
        }
    }
    
    private func handleMessageReceipt(_ data: Data) {
        // Acknowledgment that message was delivered/read
        // Format: messageId, status, timestamp
        print("Message receipt received")
    }
    
    private func handlePresenceUpdate(_ data: Data) {
        // Contact online/offline status
        // Format: jid, type (available/unavailable), lastSeen
        print("Presence update received")
    }
    
    private func handleConnectionStatus(_ data: Data) {
        // Phone battery, charging status, etc.
        print("Connection status received")
    }
    
    private func handleMediaReady(_ data: Data) {
        // Media file is ready for download
        print("Media ready for download")
    }
    
    private func handleUnknownTag(_ tag: UInt8, payload: Data) {
        print("Unknown message tag: \(tag), payload size: \(payload.count)")
    }
    
    // MARK: - Message Sending
    
    /// Create message receipt acknowledgment
    func createReceipt(messageId: String, status: ReceiptStatus) -> Data {
        // Format: [tag, messageId, status]
        var data = Data()
        data.append(0x01) // Receipt tag
        data.append(contentsOf: messageId.data(using: .utf8)!)
        data.append(status.rawValue)
        return data
    }
    
    /// Create heartbeat/ping message
    func createPing() -> Data {
        return Data([0xFF]) // Keepalive ping
    }
    
    /// Create history sync request
    func createHistoryRequest(lastSyncTimestamp: UInt64?) -> Data {
        var data = Data()
        data.append(0x03) // History sync tag
        
        if let timestamp = lastSyncTimestamp {
            var ts = timestamp
            data.append(contentsOf: withUnsafeBytes(of: &ts) { Data($0) })
        }
        
        return data
    }
    
    enum ReceiptStatus: UInt8 {
        case delivered = 0x01
        case read = 0x02
        case played = 0x03
    }
}

// MARK: - Keep Alive Manager

/// Manages heartbeat/ping to keep connection alive
final class KeepAliveManager {
    private var timer: Timer?
    private var isRunning = false
    
    var onPing: (() -> Void)?
    var pingInterval: TimeInterval = 25.0 // WhatsApp expects ping every 20-30 seconds
    
    func start() {
        guard !isRunning else { return }
        
        isRunning = true
        
        // Send initial ping
        onPing?()
        
        // Schedule recurring pings
        timer = Timer.scheduledTimer(withTimeInterval: pingInterval, repeats: true) { [weak self] _ in
            self?.onPing?()
        }
    }
    
    func stop() {
        timer?.invalidate()
        timer = nil
        isRunning = false
    }
    
    deinit {
        stop()
    }
}

// MARK: - Session Manager

/// Manages persistent session for reconnection
final class SessionManager {
    private let userDefaults = UserDefaults.standard
    private let sessionKey = "whatsapp_web_session"
    
    struct Session: Codable {
        let clientId: String
        let serverToken: String
        let clientToken: String
        let encKey: Data
        let macKey: Data
        let createdAt: Date
    }
    
    /// Save session for reconnection
    func saveSession(_ session: Session) {
        if let data = try? JSONEncoder().encode(session) {
            userDefaults.set(data, forKey: sessionKey)
        }
    }
    
    /// Load saved session
    func loadSession() -> Session? {
        guard let data = userDefaults.data(forKey: sessionKey) else { return nil }
        return try? JSONDecoder().decode(Session.self, from: data)
    }
    
    /// Clear session (logout)
    func clearSession() {
        userDefaults.removeObject(forKey: sessionKey)
    }
    
    /// Check if we have a valid session
    var hasValidSession: Bool {
        guard let session = loadSession() else { return false }
        // Session valid for 7 days
        return Date().timeIntervalSince(session.createdAt) < 7 * 24 * 60 * 60
    }
}

// MARK: - Media Download Manager

/// Manages downloading and decrypting media files
final class MediaDownloadManager {
    
    /// Download and decrypt media file
    func downloadMedia(url: URL, mediaKey: Data, mediaType: WhatsAppMediaType) async throws -> Data {
        // 1. Download encrypted file
        let (encryptedData, _) = try await URLSession.shared.data(from: url)
        
        // 2. Derive decryption keys from mediaKey
        let keys = deriveMediaKeys(mediaKey: mediaKey, mediaType: mediaType)
        
        // 3. Decrypt
        return try decrypt(data: encryptedData, keys: keys)
    }
    
    /// Derive AES and MAC keys from media key
    private func deriveMediaKeys(mediaKey: Data, mediaType: WhatsAppMediaType) -> MediaKeys {
        // HKDF-SHA256 derivation
        // salt = mediaType string
        // info = "WhatsApp Media Keys"
        
        let salt = mediaType.salt.data(using: .utf8)!
        let info = "WhatsApp Media Keys".data(using: .utf8)!
        
        // Use CryptoKit for HKDF
        let inputKey = SymmetricKey(data: mediaKey)
        let derivedKey = HKDF<SHA256>.deriveKey(
            inputKeyMaterial: inputKey,
            salt: salt,
            info: info,
            outputByteCount: 112
        )
        
        var derivedData = Data()
        derivedKey.withUnsafeBytes { bytes in
            derivedData.append(contentsOf: bytes)
        }
        
        // Split into keys
        let iv = derivedData.subdata(in: 0..<16)
        let aesKey = derivedData.subdata(in: 16..<48)
        let macKey = derivedData.subdata(in: 48..<80)
        
        return MediaKeys(iv: iv, aesKey: aesKey, macKey: macKey)
    }
    
    /// Decrypt media data
    private func decrypt(data: Data, keys: MediaKeys) throws -> Data {
        // AES-256-CBC decryption
        // Skip first 16 bytes (IV is already in keys)
        let ciphertext = data.suffix(from: min(16, data.count))
        
        // TODO: Implement actual AES decryption
        // For now return placeholder
        return ciphertext
    }
    
    struct MediaKeys {
        let iv: Data
        let aesKey: Data
        let macKey: Data
    }
    
    enum WhatsAppMediaType {
        case image
        case video
        case audio
        case document
        case sticker
        
        var salt: String {
            switch self {
            case .image: return "WhatsApp Image Keys"
            case .video: return "WhatsApp Video Keys"
            case .audio: return "WhatsApp Audio Keys"
            case .document: return "WhatsApp Document Keys"
            case .sticker: return "WhatsApp Sticker Keys"
            }
        }
    }
}
