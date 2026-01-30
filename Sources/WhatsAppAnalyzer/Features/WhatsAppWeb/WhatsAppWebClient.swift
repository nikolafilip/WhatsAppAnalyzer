import Foundation
import Combine

/// Main coordinator for WhatsApp Web connection
/// Manages WebSocket connection, Noise encryption, and authentication
@MainActor
class WhatsAppWebClient: ObservableObject {
    
    // MARK: - Types
    
    enum ConnectionState: Equatable, CustomStringConvertible {
        case disconnected
        case connecting
        case authenticating
        case connected
        case failed(String)
        
        var description: String {
            switch self {
            case .disconnected:
                return "Disconnected"
            case .connecting:
                return "Connecting..."
            case .authenticating:
                return "Waiting for QR scan..."
            case .connected:
                return "Connected"
            case .failed(let reason):
                return "Failed: \(reason)"
            }
        }
        
        static func == (lhs: ConnectionState, rhs: ConnectionState) -> Bool {
            switch (lhs, rhs) {
            case (.disconnected, .disconnected),
                 (.connecting, .connecting),
                 (.authenticating, .authenticating),
                 (.connected, .connected):
                return true
            case (.failed(let lhsReason), .failed(let rhsReason)):
                return lhsReason == rhsReason
            default:
                return false
            }
        }
    }
    
    enum ClientError: LocalizedError {
        case alreadyConnected
        case connectionFailed
        case authenticationFailed
        case encryptionFailed
        
        var errorDescription: String? {
            switch self {
            case .alreadyConnected:
                return "Already connected"
            case .connectionFailed:
                return "Failed to establish connection"
            case .authenticationFailed:
                return "Authentication failed"
            case .encryptionFailed:
                return "Encryption operation failed"
            }
        }
    }
    
    // MARK: - Properties
    
    @Published private(set) var connectionState: ConnectionState = .disconnected
    @Published private(set) var qrCodeData: Data?
    @Published private(set) var lastError: Error?
    
    private let webSocketManager: WhatsAppWebSocketManager
    private let noiseHandler: NoiseProtocolHandler
    
    private var cancellables = Set<AnyCancellable>()
    private var messageBuffer: [Data] = []
    
    // MARK: - Initialization
    
    init() {
        self.webSocketManager = WhatsAppWebSocketManager()
        self.noiseHandler = NoiseProtocolHandler()
        setupBindings()
    }
    
    // MARK: - Public Methods
    
    /// Connect to WhatsApp Web
    func connect() async {
        guard connectionState == .disconnected else {
            lastError = ClientError.alreadyConnected
            return
        }
        
        connectionState = .connecting
        
        do {
            // Initialize Noise protocol
            try noiseHandler.setup()
            print("WhatsAppWebClient: Noise protocol initialized")
            
            // Establish WebSocket connection
            try await webSocketManager.connect()
            print("WhatsAppWebClient: WebSocket connected")
            
            // Phase 2: Send handshake message
            // For now, move to authenticating state
            connectionState = .authenticating
            print("WhatsAppWebClient: Waiting for authentication")
            
            // Phase 2: Handle QR code generation and scanning
            await handleAuthentication()
            
        } catch {
            connectionState = .failed(error.localizedDescription)
            lastError = error
            print("WhatsAppWebClient: Connection failed - \(error)")
        }
    }
    
    /// Disconnect from WhatsApp Web
    func disconnect() {
        webSocketManager.disconnect()
        noiseHandler.reset()
        qrCodeData = nil
        connectionState = .disconnected
        messageBuffer.removeAll()
        print("WhatsAppWebClient: Disconnected")
    }
    
    /// Send a message to WhatsApp servers
    /// - Parameter data: Raw message data
    func sendMessage(_ data: Data) async throws {
        guard connectionState == .connected else {
            throw ClientError.connectionFailed
        }
        
        // Phase 2: Encrypt message before sending
        let encrypted = try noiseHandler.encrypt(data)
        try await webSocketManager.send(data: encrypted)
    }
    
    /// Send a text message to WhatsApp servers
    /// - Parameter text: Text message
    func sendText(_ text: String) async throws {
        guard let data = text.data(using: .utf8) else {
            throw ClientError.encryptionFailed
        }
        try await sendMessage(data)
    }
    
    // MARK: - Private Methods
    
    private func setupBindings() {
        // Bind WebSocket state changes
        webSocketManager.onStateChange = { [weak self] state in
            Task { @MainActor in
                self?.handleWebSocketStateChange(state)
            }
        }
        
        // Bind incoming messages
        webSocketManager.onMessageReceived = { [weak self] data in
            Task { @MainActor in
                self?.handleIncomingMessage(data)
            }
        }
        
        // Bind connection closed
        webSocketManager.onConnectionClosed = { [weak self] error in
            Task { @MainActor in
                self?.handleConnectionClosed(error)
            }
        }
    }
    
    private func handleWebSocketStateChange(_ state: WhatsAppWebSocketManager.ConnectionState) {
        switch state {
        case .connected:
            print("WhatsAppWebClient: WebSocket state - connected")
        case .connecting:
            print("WhatsAppWebClient: WebSocket state - connecting")
        case .disconnected:
            if connectionState != .disconnected {
                connectionState = .disconnected
            }
        case .reconnecting:
            print("WhatsAppWebClient: WebSocket state - reconnecting")
        case .failed(let error):
            connectionState = .failed(error.localizedDescription)
            lastError = error
        }
    }
    
    private func handleIncomingMessage(_ data: Data) {
        guard connectionState != .disconnected else {
            return
        }
        
        // Phase 2: Decrypt message if handshake is complete
        var processedData = data
        
        if noiseHandler.isHandshakeComplete {
            do {
                processedData = try noiseHandler.decrypt(data)
            } catch {
                print("WhatsAppWebClient: Failed to decrypt message - \(error)")
                return
            }
        }
        
        // Phase 2: Parse and handle protocol messages
        // For now, just log
        if let text = String(data: processedData, encoding: .utf8) {
            print("WhatsAppWebClient: Received - \(text.prefix(100))...")
        } else {
            print("WhatsAppWebClient: Received binary data (\(processedData.count) bytes)")
        }
        
        // Store in buffer for Phase 2 processing
        messageBuffer.append(processedData)
    }
    
    private func handleConnectionClosed(_ error: Error?) {
        noiseHandler.reset()
        qrCodeData = nil
        
        if let error = error {
            connectionState = .failed(error.localizedDescription)
            lastError = error
        } else {
            connectionState = .disconnected
        }
        
        print("WhatsAppWebClient: Connection closed - \(error?.localizedDescription ?? "clean")")
    }
    
    private func handleAuthentication() async {
        // Phase 2: Implement full authentication flow
        // 1. Generate QR code data
        // 2. Wait for user to scan
        // 3. Complete handshake
        // 4. Transition to connected state
        
        print("WhatsAppWebClient: Authentication placeholder - Phase 2 implementation")
        
        // For Phase 1, simulate QR code generation
        // In Phase 2, this will be generated from the Noise handshake
        qrCodeData = generateQRCodePlaceholder()
        
        // Phase 2: Wait for authentication complete event
        // For now, this stays in authenticating state
    }
    
    private func generateQRCodePlaceholder() -> Data {
        // Phase 2: Generate actual QR code from Noise public key + server info
        // For now, return placeholder data
        return Data("QR_PLACEHOLDER".utf8)
    }
    
    /// Mark authentication as complete (called after successful QR scan)
    /// Phase 2: This will be called by the authentication handler
    func markAuthenticated() {
        guard connectionState == .authenticating else {
            return
        }
        
        connectionState = .connected
        qrCodeData = nil
        print("WhatsAppWebClient: Authentication complete")
    }
    
    /// Get ephemeral public key for QR code generation
    /// - Returns: Public key bytes
    func getEphemeralPublicKey() throws -> Data {
        return try noiseHandler.getEphemeralPublicKey()
    }
}
