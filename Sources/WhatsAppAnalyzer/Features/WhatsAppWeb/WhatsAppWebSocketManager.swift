import Foundation

/// Manages WebSocket connection to WhatsApp Web servers
final class WhatsAppWebSocketManager: NSObject, @unchecked Sendable {
    // MARK: - Properties
    
    private var webSocketTask: URLSessionWebSocketTask?
    private let urlSession: URLSession
    private let serverURL = URL(string: "wss://web.whatsapp.com/ws")!
    
    private(set) var isConnected = false
    private(set) var connectionState: ConnectionState = .disconnected
    
    /// Incoming message handler
    var onMessageReceived: ((Data) -> Void)?
    var onConnectionEstablished: (() -> Void)?
    var onConnectionClosed: ((Error?) -> Void)?
    var onStateChange: ((ConnectionState) -> Void)?
    
    enum ConnectionState: Equatable {
        case disconnected
        case connecting
        case connected
        case reconnecting
        case failed(Error)
        
        static func == (lhs: ConnectionState, rhs: ConnectionState) -> Bool {
            switch (lhs, rhs) {
            case (.disconnected, .disconnected),
                 (.connecting, .connecting),
                 (.connected, .connected),
                 (.reconnecting, .reconnecting):
                return true
            case (.failed, .failed):
                return true
            default:
                return false
            }
        }
    }
    
    // MARK: - Initialization
    
    override init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 300
        self.urlSession = URLSession(configuration: config)
        super.init()
    }
    
    // MARK: - Connection Management
    
    /// Establish WebSocket connection to WhatsApp servers
    func connect() async throws {
        let currentState = connectionState
        guard currentState != .connecting && currentState != .connected else {
            return
        }
        
        await updateState(.connecting)
        print("WebSocket: Connecting to \(serverURL)...")
        
        var request = URLRequest(url: serverURL)
        
        // WhatsApp Web specific headers
        request.setValue("permessage-deflate; client_max_window_bits", 
                        forHTTPHeaderField: "Sec-WebSocket-Extensions")
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36", 
                        forHTTPHeaderField: "User-Agent")
        request.setValue("https://web.whatsapp.com", 
                        forHTTPHeaderField: "Origin")
        request.setValue("gzip, deflate, br", 
                        forHTTPHeaderField: "Accept-Encoding")
        request.setValue("en-US,en;q=0.9", 
                        forHTTPHeaderField: "Accept-Language")
        
        // Create WebSocket task
        webSocketTask = urlSession.webSocketTask(with: request)
        
        // Set maximum message size (WhatsApp uses large messages)
        webSocketTask?.maximumMessageSize = 10 * 1024 * 1024 // 10MB
        
        // Set delegate
        webSocketTask?.delegate = self
        
        // Resume connection
        print("WebSocket: Resuming task...")
        webSocketTask?.resume()
        
        // Wait for connection to establish
        try await waitForConnection()
        print("WebSocket: Connected successfully!")
    }
    
    /// Disconnect from server
    func disconnect() {
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        webSocketTask = nil
        
        isConnected = false
        Task { @MainActor in
            updateState(.disconnected)
        }
    }
    
    /// Send binary data over WebSocket
    func send(data: Data) async throws {
        guard isConnected else {
            throw WebSocketError.notConnected
        }
        
        try await webSocketTask?.send(.data(data))
    }
    
    /// Send text over WebSocket
    func send(text: String) async throws {
        guard isConnected else {
            throw WebSocketError.notConnected
        }
        
        try await webSocketTask?.send(.string(text))
    }
    
    // MARK: - Private Methods
    
    @MainActor
    private func updateState(_ newState: ConnectionState) {
        connectionState = newState
        onStateChange?(newState)
    }
    
    private func waitForConnection() async throws {
        // Wait up to 10 seconds for connection
        let maxAttempts = 100 // 10 seconds total (100ms * 100)
        for attempt in 0..<maxAttempts {
            // Check if already connected
            if await isConnectedState() {
                print("WebSocket: Connection established after \(attempt * 100)ms")
                return
            }
            
            // Check if failed
            if await isFailedState() {
                throw WebSocketError.connectionFailed
            }
            
            // Wait 100ms
            try await Task.sleep(nanoseconds: 100_000_000) // 100ms
        }
        
        throw WebSocketError.connectionTimeout
    }
    
    @MainActor
    private func isConnectedState() -> Bool {
        return isConnected
    }
    
    @MainActor
    private func isFailedState() -> Bool {
        if case .failed = connectionState {
            return true
        }
        return false
    }
    
    private func startReceiveLoop() {
        guard let task = webSocketTask else { return }
        
        Task {
            do {
                let message = try await task.receive()
                handleMessage(message)
                
                // Continue receiving
                if await isConnectedState() {
                    startReceiveLoop()
                }
            } catch {
                handleError(error)
            }
        }
    }
    
    private func handleMessage(_ message: URLSessionWebSocketTask.Message) {
        switch message {
        case .data(let data):
            onMessageReceived?(data)
        case .string(let text):
            // WhatsApp rarely sends text frames, but handle just in case
            if let data = text.data(using: .utf8) {
                onMessageReceived?(data)
            }
        @unknown default:
            break
        }
    }
    
    private func handleError(_ error: Error) {
        Task { @MainActor in
            isConnected = false
            updateState(.failed(error))
            onConnectionClosed?(error)
        }
    }
}

// MARK: - URLSessionWebSocketDelegate

extension WhatsAppWebSocketManager: URLSessionWebSocketDelegate {
    func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didOpenWithProtocol protocol: String?
    ) {
        Task { @MainActor in
            print("WebSocket: Delegate - didOpenWithProtocol called")
            self.isConnected = true
            self.updateState(.connected)
            self.onConnectionEstablished?()
            
            // Start receiving messages
            self.startReceiveLoop()
        }
    }
    
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        if let error = error {
            print("WebSocket: Delegate - didCompleteWithError: \(error)")
            Task { @MainActor in
                self.isConnected = false
                self.updateState(.failed(error))
                self.onConnectionClosed?(error)
            }
        }
    }
    
    func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didCloseWith closeCode: URLSessionWebSocketTask.CloseCode,
        reason: Data?
    ) {
        print("WebSocket: Delegate - didCloseWith code: \(closeCode.rawValue)")
        Task { @MainActor in
            self.isConnected = false
            self.updateState(.disconnected)
            
            let reasonString = reason.flatMap { String(data: $0, encoding: .utf8) }
            let error = WebSocketError.closed(code: closeCode, reason: reasonString)
            self.onConnectionClosed?(error)
        }
    }
}

// MARK: - Errors

enum WebSocketError: LocalizedError {
    case notConnected
    case connectionTimeout
    case connectionFailed
    case closed(code: URLSessionWebSocketTask.CloseCode, reason: String?)
    case handshakeFailed
    
    var errorDescription: String? {
        switch self {
        case .notConnected:
            return "WebSocket is not connected"
        case .connectionTimeout:
            return "Connection timed out"
        case .connectionFailed:
            return "Connection failed"
        case .closed(let code, let reason):
            return "Connection closed (code: \(code.rawValue), reason: \(reason ?? "unknown"))"
        case .handshakeFailed:
            return "WebSocket handshake failed"
        }
    }
}
