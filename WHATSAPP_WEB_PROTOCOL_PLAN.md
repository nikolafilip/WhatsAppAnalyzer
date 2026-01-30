# WhatsApp Web Protocol Implementation Plan

## Overview

Implement real-time WhatsApp sync by reverse-engineering the WhatsApp Web protocol, enabling access to complete chat history without the 3-month export limitation.

**Timeline**: 6-8 weeks  
**Complexity**: High  
**Risk**: Medium (protocol changes require updates)  

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    WhatsAppAnalyzer                              │
├─────────────────────────────────────────────────────────────────┤
│  UI Layer                                                        │
│  ├── QRCodeAuthView (scan to connect)                           │
│  ├── ConnectionStatusView (online/offline)                      │
│  ├── SyncProgressView (initial history download)                │
│  └── RealTimeChatView (live message updates)                    │
├─────────────────────────────────────────────────────────────────┤
│  WhatsAppWebClient                                               │
│  ├── WebSocketManager (wss://web.whatsapp.com)                  │
│  ├── NoiseProtocolHandler (Curve25519 encryption)               │
│  ├── ProtobufParser (binary message protocol)                   │
│  ├── QRCodeAuth (pairing flow)                                  │
│  ├── MediaDownloader (encrypted attachments)                    │
│  └── KeepAliveManager (heartbeat/ping)                          │
├─────────────────────────────────────────────────────────────────┤
│  Sync Engine                                                     │
│  ├── InitialSync (download all history)                         │
│  ├── IncrementalSync (real-time updates)                        │
│  ├── MessageDeduplication (prevent duplicates)                  │
│  └── SyncStateManager (track last sync)                         │
├─────────────────────────────────────────────────────────────────┤
│  Data Layer (SwiftData)                                          │
│  ├── Conversation                                                │
│  ├── Message                                                     │
│  ├── Contact                                                     │
│  ├── MediaAttachment                                             │
│  └── SyncMetadata                                                │
└─────────────────────────────────────────────────────────────────┘
         │
         │ WebSocket (wss://web.whatsapp.com/ws)
         ▼
┌─────────────────────────────────────────────────────────────────┐
│              WhatsApp Servers                                    │
│         (E2E Encrypted Protocol)                                 │
└─────────────────────────────────────────────────────────────────┘
         │
         │ Mobile Phone Sync
         ▼
┌─────────────────────────────────────────────────────────────────┐
│              User's Phone                                        │
│         (WhatsApp Mobile App)                                    │
└─────────────────────────────────────────────────────────────────┘
```

---

## Technical Components

### 1. WebSocket Connection Manager

**Purpose**: Maintain persistent WebSocket connection to WhatsApp servers

```swift
class WebSocketManager: NSObject {
    private var webSocketTask: URLSessionWebSocketTask?
    private let urlSession: URLSession
    
    // Connection state
    @Published var isConnected = false
    @Published var connectionState: ConnectionState = .disconnected
    
    enum ConnectionState {
        case disconnected
        case connecting
        case awaitingQRScan
        case authenticating
        case connected
        case reconnecting
    }
    
    func connect() async throws {
        let url = URL(string: "wss://web.whatsapp.com/ws")!
        var request = URLRequest(url: url)
        request.setValue("permessage-deflate; client_max_window_bits", forHTTPHeaderField: "Sec-WebSocket-Extensions")
        
        webSocketTask = urlSession.webSocketTask(with: request)
        webSocketTask?.delegate = self
        webSocketTask?.resume()
        
        // Start message receive loop
        await receiveMessages()
    }
    
    func sendProtobuf(_ data: Data) async throws {
        // Encrypt and send
        let encrypted = try noiseProtocol.encrypt(data)
        try await webSocketTask?.send(.data(encrypted))
    }
    
    private func receiveMessages() async {
        while isConnected {
            do {
                let message = try await webSocketTask?.receive()
                handleMessage(message)
            } catch {
                handleError(error)
            }
        }
    }
}
```

### 2. Noise Protocol Encryption

**Purpose**: Implement Curve25519-based encryption (Noise_IK pattern)

```swift
class NoiseProtocolHandler {
    // Keys
    private var ephemeralKeyPair: Curve25519.KeyAgreement.PrivateKey
    private var staticKeyPair: Curve25519.KeyAgreement.PrivateKey
    private var remoteStaticKey: Curve25519.KeyAgreement.PublicKey?
    
    // Cipher states
    private var sendingCipher: CipherState?
    private var receivingCipher: CipherState?
    
    func initializeHandshake() -> Data {
        // Generate ephemeral keypair
        ephemeralKeyPair = Curve25519.KeyAgreement.PrivateKey()
        
        // Create handshake payload
        let ephemeralPublicKey = ephemeralKeyPair.publicKey.rawRepresentation
        let clientId = generateClientId()
        
        // Build Noise handshake message
        var handshake = Data()
        handshake.append(ephemeralPublicKey)
        handshake.append(clientId)
        
        return handshake
    }
    
    func completeHandshake(serverResponse: Data) throws {
        // Extract server ephemeral key
        let serverEphemeralKey = try Curve25519.KeyAgreement.PublicKey(
            rawRepresentation: serverResponse.prefix(32)
        )
        
        // Perform ECDH
        let sharedSecret = try ephemeralKeyPair.sharedSecretFromKeyAgreement(
            with: serverEphemeralKey
        )
        
        // Derive cipher keys using HKDF
        let (sendingKey, receivingKey) = deriveCipherKeys(from: sharedSecret)
        
        sendingCipher = CipherState(key: sendingKey)
        receivingCipher = CipherState(key: receivingKey)
    }
    
    func encrypt(plaintext: Data) throws -> Data {
        guard let cipher = sendingCipher else {
            throw NoiseError.notInitialized
        }
        return try cipher.encrypt(plaintext)
    }
    
    func decrypt(ciphertext: Data) throws -> Data {
        guard let cipher = receivingCipher else {
            throw NoiseError.notInitialized
        }
        return try cipher.decrypt(ciphertext)
    }
}
```

### 3. Protobuf Message Protocol

**Purpose**: Parse WhatsApp's binary protocol buffer messages

```swift
// Generated from WhatsApp proto definitions
struct WhatsAppProtobuf {
    // WebMessageInfo - main message container
    struct WebMessageInfo: ProtobufMessage {
        var key: MessageKey
        var message: Message
        var messageTimestamp: UInt64
        var status: MessageStatus
        var participant: String?
        var mediaData: MediaData?
        
        static func decode(from data: Data) throws -> WebMessageInfo {
            // Parse using SwiftProtobuf
            return try WebMessageInfo(serializedData: data)
        }
    }
    
    // Message types
    enum MessageType {
        case conversation(String)           // Text message
        case imageMessage(ImageMessage)     // Image
        case videoMessage(VideoMessage)     // Video
        case audioMessage(AudioMessage)     // Audio
        case documentMessage(DocumentMessage) // Document
        case stickerMessage(StickerMessage) // Sticker
        case extendedTextMessage(ExtendedTextMessage) // Links/previews
    }
}

class ProtobufParser {
    func parseMessage(_ data: Data) throws -> ParsedMessage {
        let protoMessage = try WhatsAppProtobuf.WebMessageInfo.decode(from: data)
        
        // Extract common fields
        let timestamp = Date(timeIntervalSince1970: TimeInterval(protoMessage.messageTimestamp))
        let sender = protoMessage.key.remoteJid
        let messageId = protoMessage.key.id
        
        // Parse message content based on type
        let (content, messageType) = parseContent(protoMessage.message)
        
        return ParsedMessage(
            id: messageId,
            timestamp: timestamp,
            sender: sender,
            content: content,
            messageType: messageType,
            mediaData: protoMessage.mediaData
        )
    }
    
    private func parseContent(_ message: WhatsAppProtobuf.Message) -> (String, MessageType) {
        // Extract text or media info based on message type
        switch message {
        case .conversation(let text):
            return (text, .text)
        case .imageMessage(let image):
            return (image.caption ?? "[Image]", .media)
        case .videoMessage(let video):
            return (video.caption ?? "[Video]", .media)
        // ... etc
        }
    }
}
```

### 4. QR Code Authentication Flow

**Purpose**: Pair with user's phone via QR code

```swift
class QRCodeAuthManager {
    @Published var qrCodeData: Data?
    @Published var authState: AuthState = .awaitingScan
    
    enum AuthState {
        case awaitingScan        // Show QR code
        case scanning           // User is scanning
        case authenticating     // Server handshake
        case authenticated      // Connected!
        case failed(Error)
    }
    
    func startPairing() async throws {
        // Generate client identity
        let clientId = generateClientId()
        let publicKey = noiseProtocol.getPublicKey()
        
        // Create QR code payload
        let qrPayload = createQRCodePayload(
            clientId: clientId,
            publicKey: publicKey,
            serverRef: generateServerRef()
        )
        
        // Display QR code
        await MainActor.run {
            self.qrCodeData = qrPayload
            self.authState = .awaitingScan
        }
        
        // Wait for server response (phone scanned QR)
        try await waitForPairingResponse(timeout: 120)
    }
    
    private func createQRCodePayload(clientId: String, publicKey: Data, serverRef: String) -> Data {
        // Format: ref,key,clientId
        let payload = "\(serverRef),\(publicKey.base64EncodedString()),\(clientId)"
        return payload.data(using: .utf8)!
    }
    
    func handlePairingResponse(_ response: PairingResponse) async throws {
        authState = .authenticating
        
        // Complete Noise handshake with server credentials
        try await noiseProtocol.completeHandshake(
            serverPublicKey: response.serverPublicKey,
            credentials: response.credentials
        )
        
        // Store session credentials for reconnection
        try await storeSessionCredentials(response)
        
        authState = .authenticated
    }
}

// QR Code View
struct QRCodeAuthView: View {
    @StateObject private var authManager = QRCodeAuthManager()
    
    var body: some View {
        VStack(spacing: 20) {
            if let qrData = authManager.qrCodeData {
                QRCodeImage(data: qrData)
                    .frame(width: 300, height: 300)
                
                Text("Scan this QR code with WhatsApp on your phone")
                    .font(.headline)
                
                Text("Settings → Linked Devices → Link a Device")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            StatusView(state: authManager.authState)
        }
        .padding()
    }
}
```

### 5. Media Download & Decryption

**Purpose**: Download and decrypt media attachments

```swift
class MediaDownloader {
    func downloadMedia(from message: ParsedMessage) async throws -> MediaAttachment {
        guard let mediaData = message.mediaData else {
            throw MediaError.noMediaData
        }
        
        // Download encrypted media
        let encryptedData = try await downloadEncryptedMedia(
            url: mediaData.url,
            mediaKey: mediaData.mediaKey
        )
        
        // Decrypt using media key
        let decryptedData = try decryptMedia(
            encryptedData: encryptedData,
            mediaKey: mediaData.mediaKey,
            mediaType: message.messageType
        )
        
        // Save to local storage
        let attachment = try await saveMedia(
            data: decryptedData,
            filename: mediaData.filename,
            mimeType: mediaData.mimeType
        )
        
        return attachment
    }
    
    private func decryptMedia(
        encryptedData: Data,
        mediaKey: Data,
        mediaType: MessageType
    ) throws -> Data {
        // HKDF key derivation based on media type
        let key = deriveMediaKey(mediaKey: mediaKey, mediaType: mediaType)
        
        // AES-256-CBC decryption
        let iv = encryptedData.prefix(16)
        let ciphertext = encryptedData.suffix(from: 16)
        
        return try AES.decrypt(ciphertext, key: key, iv: iv)
    }
}
```

### 6. Sync Engine

**Purpose**: Manage initial history download and real-time updates

```swift
class SyncEngine {
    @Published var syncState: SyncState = .idle
    @Published var syncProgress: SyncProgress?
    
    struct SyncProgress {
        let downloadedMessages: Int
        let totalMessages: Int
        let currentChat: String
        let percentage: Double
    }
    
    enum SyncState {
        case idle
        case initialSync(progress: SyncProgress)
        case incrementalSync
        case upToDate
        case failed(Error)
    }
    
    // Initial full history download
    func performInitialSync() async throws {
        syncState = .initialSync(progress: SyncProgress(
            downloadedMessages: 0,
            totalMessages: 0,
            currentChat: "",
            percentage: 0
        ))
        
        // Request history sync from server
        let historyRequest = HistorySyncRequest(
            lastMessageTimestamp: nil, // Get all
            chunkSize: 500
        )
        
        try await webClient.sendHistoryRequest(historyRequest)
        
        // Process incoming history chunks
        var totalMessages = 0
        var processedChats: Set<String> = []
        
        for await chunk in webClient.historyChunks {
            totalMessages += chunk.messages.count
            processedChats.insert(chunk.chatId)
            
            // Save to database
            try await saveHistoryChunk(chunk)
            
            // Update progress
            await MainActor.run {
                self.syncState = .initialSync(progress: SyncProgress(
                    downloadedMessages: totalMessages,
                    totalMessages: chunk.estimatedTotal,
                    currentChat: chunk.chatName,
                    percentage: Double(totalMessages) / Double(chunk.estimatedTotal)
                ))
            }
        }
        
        syncState = .upToDate
    }
    
    // Real-time incremental updates
    func handleRealtimeMessage(_ message: ParsedMessage) async {
        // Check if already exists (deduplication)
        guard !await messageExists(message.id) else { return }
        
        // Save to database
        try? await saveMessage(message)
        
        // Notify UI
        await MainActor.run {
            NotificationCenter.default.post(
                name: .newMessageReceived,
                object: message
            )
        }
    }
}
```

### 7. Complete WhatsAppWebClient

```swift
@MainActor
class WhatsAppWebClient: ObservableObject {
    // Subsystems
    private let webSocket = WebSocketManager()
    private let noiseProtocol = NoiseProtocolHandler()
    private let protobufParser = ProtobufParser()
    private let qrAuth = QRCodeAuthManager()
    private let syncEngine = SyncEngine()
    private let mediaDownloader = MediaDownloader()
    
    // Public state
    @Published var connectionState: ConnectionState = .disconnected
    @Published var isAuthenticated = false
    @Published var lastError: Error?
    
    // MARK: - Connection
    
    func connect() async throws {
        connectionState = .connecting
        
        // 1. Establish WebSocket
        try await webSocket.connect()
        
        // 2. Perform handshake
        connectionState = .handshaking
        try await performNoiseHandshake()
        
        // 3. Authenticate (or restore session)
        if let savedSession = try? restoreSession() {
            try await restoreAuthentication(savedSession)
        } else {
            try await performQRAuthentication()
        }
        
        connectionState = .connected
        isAuthenticated = true
        
        // 4. Start message handlers
        await startMessageHandlers()
        
        // 5. Perform initial sync if needed
        if !hasCompleteHistory {
            try await syncEngine.performInitialSync()
        }
    }
    
    func disconnect() {
        webSocket.disconnect()
        connectionState = .disconnected
        isAuthenticated = false
    }
    
    // MARK: - Message Handling
    
    private func startMessageHandlers() async {
        // Handle incoming messages
        for await message in webSocket.incomingMessages {
            do {
                let decrypted = try noiseProtocol.decrypt(message)
                let parsed = try protobufParser.parseMessage(decrypted)
                
                await handleParsedMessage(parsed)
            } catch {
                handleError(error)
            }
        }
    }
    
    private func handleParsedMessage(_ message: ParsedMessage) async {
        switch message.type {
        case .chatHistory:
            await syncEngine.handleHistoryChunk(message)
        case .chatUpdate:
            await syncEngine.handleRealtimeMessage(message)
        case .presence:
            await handlePresenceUpdate(message)
        case .media:
            await handleMediaMessage(message)
        default:
            break
        }
    }
    
    // MARK: - Keep Alive
    
    private func startKeepAlive() async {
        // Send ping every 20-30 seconds to keep connection alive
        while connectionState == .connected {
            try? await Task.sleep(nanoseconds: 25_000_000_000) // 25s
            try? await sendPing()
        }
    }
}
```

---

## Implementation Phases

### Phase 1: Foundation (Week 1-2)

**Goals**: Basic connection and encryption

**Tasks**:
- [ ] Set up WebSocket connection to web.whatsapp.com
- [ ] Implement Curve25519 key generation
- [ ] Implement Noise protocol handshake
- [ ] Create QR code generation and display
- [ ] Basic protobuf message parsing

**Deliverables**:
- Connection established
- QR code displayed
- Handshake completed
- Basic message receive loop

### Phase 2: Authentication & Sync (Week 3-4)

**Goals**: Full pairing and initial sync

**Tasks**:
- [ ] Complete QR code pairing flow
- [ ] Handle server authentication response
- [ ] Request and receive chat list
- [ ] Download message history in chunks
- [ ] Save messages to SwiftData

**Deliverables**:
- Successfully pair with phone
- Download all chat history
- Display conversations in UI
- Progress bar for sync

### Phase 3: Real-time Updates (Week 5)

**Goals**: Live message updates

**Tasks**:
- [ ] Handle incoming real-time messages
- [ ] Message deduplication
- [ ] Live UI updates when new messages arrive
- [ ] Presence/online status updates
- [ ] Typing indicators (optional)

**Deliverables**:
- New messages appear instantly
- UI updates automatically
- No duplicates on re-sync

### Phase 4: Media Support (Week 6)

**Goals**: Images, videos, documents

**Tasks**:
- [ ] Media key derivation
- [ ] Download encrypted media
- [ ] Decrypt media files
- [ ] Thumbnail generation
- [ ] Media viewer UI

**Deliverables**:
- View images and videos
- Download documents
- Media gallery view

### Phase 5: Polish & Reconnection (Week 7-8)

**Goals**: Production readiness

**Tasks**:
- [ ] Session persistence (reconnect without QR)
- [ ] Connection recovery (auto-reconnect)
- [ ] Error handling and retry logic
- [ ] Battery optimization
- [ ] Background sync support

**Deliverables**:
- Auto-reconnect on disconnect
- No QR scan needed for reconnection
- Robust error handling
- Production-ready stability

---

## Dependencies

```swift
// Package.swift dependencies

// WebSocket
.package(url: "https://github.com/vapor/websocket-kit.git", from: "2.0.0")

// Cryptography
.package(url: "https://github.com/jedisct1/swift-sodium.git", from: "0.9.0")

// Protobuf
.package(url: "https://github.com/apple/swift-protobuf.git", from: "1.0.0")

// QR Code
.package(url: "https://github.com/dmrschmidt/QRCode.git", from: "1.0.0")

// Crypto
.package(url: "https://github.com/apple/swift-crypto.git", from: "2.0.0")
```

---

## Challenges & Mitigations

### Challenge 1: Protocol Changes
**Risk**: WhatsApp updates protocol, app breaks
**Mitigation**:
- Monitor protocol changes automatically
- Implement version detection
- Graceful degradation (show "update needed")
- Community-driven updates

### Challenge 2: Account Ban
**Risk**: WhatsApp detects unofficial client, bans account
**Mitigation**:
- Mimic official WhatsApp Web client exactly
- Use same user-agent, headers, timing
- Rate limiting to avoid detection
- Clear warnings in app

### Challenge 3: Complexity
**Risk**: Implementation too complex, never completes
**Mitigation**:
- Start with reference libraries (Baileys.js)
- Port from TypeScript/JavaScript gradually
- Use existing Noise protocol implementations
- Incremental development (phases)

### Challenge 4: Battery & Performance
**Risk**: WebSocket drains battery, UI lags with large chats
**Mitigation**:
- Efficient SwiftData queries
- Lazy loading for message history
- Batch database writes
- Background sync only on WiFi

---

## Legal & Ethical Considerations

### Terms of Service
WhatsApp's ToS prohibits:
- Reverse engineering
- Using unofficial clients
- Automated data extraction

**Implications**:
- Risk of account suspension
- App cannot be distributed on App Store
- Users must be informed of risks

### Mitigations
1. **User Consent**: Clear warnings about ToS violation
2. **Rate Limiting**: Don't overwhelm WhatsApp servers
3. **No Spam**: Only read, never send messages
4. **Educational**: Position as personal data analysis tool

### Distribution
- **Mac App Store**: Likely rejected due to ToS violation
- **Direct Download**: Users download from GitHub/releases
- **Homebrew**: `brew install whatsapp-analyzer`

---

## Testing Strategy

### Unit Tests
- Encryption/decryption round-trip
- Protobuf parsing
- Message deduplication
- Media key derivation

### Integration Tests
- Full pairing flow
- Message sync
- Reconnection
- Media download

### Manual Testing
- Test with multiple accounts
- Large chat histories (10k+ messages)
- Various media types
- Network interruptions

---

## Success Criteria

✅ Can pair with phone via QR code  
✅ Downloads complete chat history (>3 months)  
✅ New messages appear in real-time  
✅ Media files viewable  
✅ Stable connection for 24+ hours  
✅ Auto-reconnects after network issues  
✅ No duplicate messages  
✅ Battery efficient (<5% per day)  

---

## Next Steps

1. **Research**: Study existing implementations (Baileys.js)
2. **Prototype**: Basic WebSocket + Noise handshake
3. **Test**: Pair with test account
4. **Iterate**: Add features incrementally

**Estimated Timeline**: 6-8 weeks to production-ready

**Priority**: High - this unlocks the full potential of the app

---

*This is an ambitious but achievable project that will transform the app from a manual export tool to a real-time chat analyzer.*
