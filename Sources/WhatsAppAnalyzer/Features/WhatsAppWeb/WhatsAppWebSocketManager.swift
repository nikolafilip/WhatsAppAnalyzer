import Foundation

/// Manages WebSocket connection to WhatsApp Web servers
final class WhatsAppWebSocketManager: NSObject {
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
        
        updateState(.connecting)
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
        
        // Resume connection
        print("WebSocket: Resuming task...")
        webSocketTask?.resume()
        
        // Wait for connection to establish
        do {
            try await waitForConnection()
            print("WebSocket: Connected successfully!")
        } catch {
            print("WebSocket: Connection failed - \(error)")
            throw error
        }
    }
    
    /// Disconnect from server
    func disconnect() {
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        webSocketTask = nil
        
        isConnected = false
        updateState(.disconnected)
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
    
    private func updateState(_ newState: ConnectionState) {
        connectionState = newState
        onStateChange?(newState)
    }
    
    private func waitForConnection() async throws {
        // Wait up to 10 seconds for connection
        let maxAttempts = 50
        for _ in 0..<maxAttempts {
            if isConnected {
                return
            }
            
            let currentState = connectionState
            if case .failed(let error) = currentState {
                throw error
            }
            
            try await Task.sleep(nanoseconds: 200_000_000) // 200ms
        }
        
        throw WebSocketError.connectionTimeout
    }
    
    private func startReceiveLoop() {
        guard let task = webSocketTask else { return }
        
        Task {
            do {
                let message = try await task.receive()
                handleMessage(message)
                
                // Continue receiving
                if isConnected {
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
        isConnected = false
        updateState(.failed(error))
        onConnectionClosed?(error)
    }
}

// MARK: - URLSessionWebSocketDelegate

extension WhatsAppWebSocketManager: URLSessionWebSocketDelegate {
    func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didOpenWithProtocol protocol: String?
    ) {
        isConnected = true
        updateState(.connected)
        onConnectionEstablished?()
        
        // Start receiving messages
        startReceiveLoop()
    }
    
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        if let error = error {
            handleError(error)
        }
    }
    
    func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didCloseWith closeCode: URLSessionWebSocketTask.CloseCode,
        reason: Data?
    ) {
        isConnected = false
        updateState(.disconnected)
        
        let reasonString = reason.flatMap { String(data: $0, encoding: .utf8) }
        let error = WebSocketError.closed(code: closeCode, reason: reasonString)
        onConnectionClosed?(error)
    }
}

// MARK: - Errors

enum WebSocketError: LocalizedError {
    case notConnected
    case connectionTimeout
    case closed(code: URLSessionWebSocketTask.CloseCode, reason: String?)
    case handshakeFailed
    
    var errorDescription: String? {
        switch self {
        case .notConnected:
            return "WebSocket is not connected"
        case .connectionTimeout:
            return "Connection timed out"
        case .closed(let code, let reason):
            return "Connection closed (code: \(code.rawValue), reason: \(reason ?? "unknown"))"
        case .handshakeFailed:
            return "WebSocket handshake failed"
        }
    }
}
