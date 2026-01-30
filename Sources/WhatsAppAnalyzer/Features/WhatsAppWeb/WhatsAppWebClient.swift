import Foundation
import SwiftUI
import Combine

/// Integrated WhatsApp Web client - wires all components together
@MainActor
final class WhatsAppWebClient: ObservableObject {
    // MARK: - Components
    
    private let webSocket = WorkingWebSocketManager()
    private let noiseHandler = WhatsAppNoiseHandler()
    private let qrManager = QRCodePairingManager()
    private let messageHandler = WhatsAppMessageHandler()
    private let sessionManager = SessionManager()
    private let keepAlive = KeepAliveManager()
    
    // MARK: - Published State
    
    @Published var connectionState: ConnectionState = .disconnected
    @Published var qrCodeImage: NSImage?
    @Published var lastError: String?
    @Published var messages: [String] = []
    @Published var isAuthenticated = false
    
    enum ConnectionState: Equatable {
        case disconnected
        case connecting
        case awaitingQRScan
        case authenticating
        case connected
        case failed(String)
        
        var description: String {
            switch self {
            case .disconnected:
                return "Disconnected"
            case .connecting:
                return "Connecting..."
            case .awaitingQRScan:
                return "Scan QR code with your phone"
            case .authenticating:
                return "Authenticating..."
            case .connected:
                return "Connected"
            case .failed(let reason):
                return "Failed: \(reason)"
            }
        }
        
        var color: Color {
            switch self {
            case .disconnected:
                return .gray
            case .connecting, .awaitingQRScan, .authenticating:
                return .orange
            case .connected:
                return .green
            case .failed:
                return .red
            }
        }
    }
    
    // MARK: - Initialization
    
    init() {
        setupHandlers()
    }
    
    private func setupHandlers() {
        // WebSocket handlers
        webSocket.onConnectionEstablished = { [weak self] in
            // Connection established is now handled in connect() method
            // This callback is triggered but we've already sent the handshake
            self?.log("WebSocket connection established callback")
        }
        
        webSocket.onConnectionClosed = { [weak self] error in
            if let error = error {
                self?.log("Connection closed: \(error.localizedDescription)")
                self?.connectionState = .failed(error.localizedDescription)
            } else {
                self?.log("Connection closed normally")
                self?.connectionState = .disconnected
            }
            self?.isAuthenticated = false
        }
        
        webSocket.onMessageReceived = { [weak self] data in
            self?.handleIncomingMessage(data)
        }
        
        // QR Manager handlers
        qrManager.onQRCodeScanned = { [weak self] in
            Task { @MainActor in
                self?.log("QR code scanned by phone")
                self?.connectionState = .authenticating
            }
        }
        
        qrManager.onPairingCompleted = { [weak self] credentials in
            Task { @MainActor in
                self?.handlePairingCompleted(credentials)
            }
        }
        
        qrManager.onPairingFailed = { [weak self] error in
            Task { @MainActor in
                self?.log("Pairing failed: \(error.localizedDescription)")
                self?.connectionState = .failed(error.localizedDescription)
            }
        }
        
        // Message handler
        messageHandler.onMessageReceived = { [weak self] message in
            Task { @MainActor in
                self?.log("Received message: \(message.key.id)")
            }
        }
        
        // Keep alive
        keepAlive.onPing = { [weak self] in
            Task { [weak self] in
                try? await self?.sendPing()
            }
        }
    }
    
    // MARK: - Connection Management
    
    private var currentClientId: String?
    private var currentServerRef: String?
    
    /// Start connection process
    func connect() async {
        guard connectionState == .disconnected else {
            log("Already connected or connecting")
            return
        }
        
        connectionState = .connecting
        lastError = nil
        log("Starting connection...")
        
        do {
            // Check for existing session
            if sessionManager.hasValidSession {
                log("Found existing session, attempting to restore...")
                // TODO: Implement session restoration
            }
            
            // Step 1: Initialize Noise handler and generate ephemeral keys
            noiseHandler.initialize()
            log("Noise handler initialized, ephemeral keys generated")
            
            // Step 2: Generate client identity
            let clientId = generateClientId()
            let serverRef = generateServerRef()
            currentClientId = clientId
            currentServerRef = serverRef
            
            log("Client ID: \(clientId)")
            log("Server Ref: \(serverRef)")
            log("Public Key: \(noiseHandler.getEphemeralPublicKey().base64EncodedString().prefix(20))...")
            
            // Step 3: Connect WebSocket
            try await webSocket.connect()
            log("WebSocket connected successfully")
            
            // Step 4: IMMEDIATELY send Noise handshake (must happen within 1 second)
            log("Sending Noise handshake immediately...")
            let handshakeMessage = try noiseHandler.createHandshakeMessage(clientId: clientId)
            
            // Debug: log the bytes
            let hexString = handshakeMessage.map { String(format: "%02x", $0) }.joined(separator: " ")
            log("Handshake hex: \(hexString)")
            log("First 10 bytes: \(Array(handshakeMessage.prefix(10)))")
            
            try await webSocket.send(data: handshakeMessage)
            log("✅ Handshake message sent (\(handshakeMessage.count) bytes)")
            
            // Small delay to see if server responds
            try? await Task.sleep(nanoseconds: 500_000_000) // 500ms
            log("After send delay - checking if still connected...")
            
            // Step 5: Update state and generate QR code for display
            connectionState = .awaitingQRScan
            generateQRCode()
            
        } catch {
            log("Connection failed: \(error.localizedDescription)")
            connectionState = .failed(error.localizedDescription)
        }
    }
    
    /// Disconnect and cleanup
    func disconnect() {
        log("Disconnecting...")
        keepAlive.stop()
        webSocket.disconnect()
        qrManager.reset()
        connectionState = .disconnected
        isAuthenticated = false
        qrCodeImage = nil
    }
    
    /// Logout and clear session
    func logout() {
        log("Logging out...")
        disconnect()
        sessionManager.clearSession()
        log("Session cleared")
    }
    
    // MARK: - Private Methods
    
    private func generateQRCode() {
        guard let clientId = currentClientId, let serverRef = currentServerRef else {
            log("Cannot generate QR code: missing clientId or serverRef")
            return
        }
        
        let publicKey = noiseHandler.getEphemeralPublicKey()
        
        log("Generating QR code...")
        log("Client ID: \(clientId)")
        log("Public Key: \(publicKey.base64EncodedString().prefix(20))...")
        log("Server Ref: \(serverRef)")
        
        // Generate QR code (server already knows our key from handshake)
        if let qrImage = qrManager.generateQRCode(
            clientId: clientId,
            publicKey: publicKey,
            serverRef: serverRef
        ) {
            qrCodeImage = qrImage
            log("QR code generated successfully (server already has our key from handshake)")
        } else {
            log("Failed to generate QR code")
            connectionState = .failed("QR generation failed")
        }
    }
    
    private func handlePairingCompleted(_ credentials: QRCodePairingManager.PairingCredentials) {
        log("Pairing completed successfully!")
        
        // Save session
        let session = SessionManager.Session(
            clientId: credentials.clientId,
            serverToken: credentials.serverToken,
            clientToken: credentials.clientToken,
            encKey: credentials.encKey,
            macKey: credentials.macKey,
            createdAt: Date()
        )
        sessionManager.saveSession(session)
        
        isAuthenticated = true
        connectionState = .connected
        
        // Start keepalive
        keepAlive.start()
        
        log("Session saved, connection established")
    }
    
    private func handleIncomingMessage(_ data: Data) {
        // Pass to message handler
        messageHandler.processMessage(data: data)
    }
    
    private func sendPing() async throws {
        let pingData = messageHandler.createPing()
        try await webSocket.send(data: pingData)
        log("Ping sent")
    }
    
    private func log(_ message: String) {
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        let logMessage = "[\(timestamp)] \(message)"
        messages.append(logMessage)
        print(logMessage)
        
        // Keep only last 100 messages
        if messages.count > 100 {
            messages.removeFirst(messages.count - 100)
        }
    }
    
    // MARK: - Helper Methods
    
    private func generateClientId() -> String {
        // Generate random client ID (base64 encoded)
        let bytes = (0..<16).map { _ in UInt8.random(in: 0...255) }
        return Data(bytes).base64EncodedString()
    }
    
    private func generateServerRef() -> String {
        // Generate server reference (base64 encoded)
        let bytes = (0..<16).map { _ in UInt8.random(in: 0...255) }
        return Data(bytes).base64EncodedString()
    }
}

// MARK: - Test UI

struct WhatsAppWebTestView: View {
    @StateObject private var client = WhatsAppWebClient()
    @State private var showingLogs = true
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            headerView
            
            // Status indicator
            statusView
            
            // QR Code (when available)
            if let qrImage = client.qrCodeImage {
                qrCodeSection(qrImage)
            }
            
            // Control buttons
            controlButtons
            
            // Debug logs
            if showingLogs {
                logsView
            }
        }
        .padding()
        .frame(minWidth: 600, minHeight: 500)
    }
    
    private var headerView: some View {
        VStack(spacing: 8) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 40))
                .foregroundColor(.green)
            
            Text("WhatsApp Web Protocol Test")
                .font(.title)
                .fontWeight(.bold)
            
            Text("Real-time connection test")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
    
    private var statusView: some View {
        HStack {
            Circle()
                .fill(client.connectionState.color)
                .frame(width: 12, height: 12)
            
            Text(client.connectionState.description)
                .font(.headline)
            
            if client.isAuthenticated {
                Image(systemName: "checkmark.shield.fill")
                    .foregroundColor(.green)
                    .help("Authenticated")
            }
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .cornerRadius(8)
    }
    
    private func qrCodeSection(_ image: NSImage) -> some View {
        VStack(spacing: 12) {
            Text("Scan this QR code with WhatsApp on your phone")
                .font(.headline)
            
            Text("Settings → Linked Devices → Link a Device")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Image(nsImage: image)
                .resizable()
                .interpolation(.none)
                .frame(width: 250, height: 250)
                .background(Color.white)
                .cornerRadius(12)
                .shadow(radius: 2)
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .cornerRadius(12)
    }
    
    private var controlButtons: some View {
        HStack(spacing: 12) {
            Button(action: {
                Task {
                    await client.connect()
                }
            }) {
                Label("Connect", systemImage: "bolt.fill")
            }
            .buttonStyle(.borderedProminent)
            .disabled(client.connectionState != .disconnected)
            
            Button(action: {
                client.disconnect()
            }) {
                Label("Disconnect", systemImage: "bolt.slash.fill")
            }
            .buttonStyle(.bordered)
            .disabled(client.connectionState == .disconnected)
            
            Button(action: {
                client.logout()
            }) {
                Label("Logout", systemImage: "escape")
            }
            .buttonStyle(.bordered)
            .disabled(!client.isAuthenticated)
            
            Spacer()
            
            Toggle("Show Logs", isOn: $showingLogs)
        }
    }
    
    private var logsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Debug Logs")
                    .font(.headline)
                Spacer()
                Text("\(client.messages.count) messages")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 4) {
                    ForEach(client.messages.reversed(), id: \.self) { message in
                        Text(message)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(maxHeight: 200)
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .cornerRadius(8)
    }
}

#Preview {
    WhatsAppWebTestView()
}
