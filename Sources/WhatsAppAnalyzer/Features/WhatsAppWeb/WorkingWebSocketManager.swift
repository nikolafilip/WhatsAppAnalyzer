import Foundation

/// Working WebSocket manager WITHOUT delegate pattern
/// Uses state polling and blocking receive() for bidirectional communication
@MainActor
final class WorkingWebSocketManager {
    
    // MARK: - Properties
    
    private var webSocketTask: URLSessionWebSocketTask?
    private let urlSession: URLSession
    private let serverURL = URL(string: "wss://web.whatsapp.com/ws")!
    
    private(set) var isConnected = false
    private var isRunning = false
    private var receiveTask: Task<Void, Never>?
    
    /// Callbacks (non-optional for simplicity)
    var onMessageReceived: (@MainActor (Data) -> Void) = { _ in }
    var onConnectionEstablished: (@MainActor () -> Void) = {}
    var onConnectionClosed: (@MainActor (Error?) -> Void) = { _ in }
    var onStateChange: (@MainActor (ConnectionState) -> Void) = { _ in }
    
    enum ConnectionState: Equatable {
        case disconnected
        case connecting
        case connected
        case failed(Error)
        
        static func == (lhs: ConnectionState, rhs: ConnectionState) -> Bool {
            switch (lhs, rhs) {
            case (.disconnected, .disconnected),
                 (.connecting, .connecting),
                 (.connected, .connected):
                return true
            case (.failed, .failed):
                return true
            default:
                return false
            }
        }
    }
    
    // MARK: - Initialization
    
    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 300
        self.urlSession = URLSession(configuration: config)
    }
    
    // MARK: - Connection Management
    
    /// Establish WebSocket connection
    func connect() async throws {
        guard !isConnected && !isRunning else {
            throw WorkingWebSocketError.alreadyConnected
        }
        
        isRunning = true
        updateState(.connecting)
        print("WorkingWebSocket: Starting connection to \(serverURL)")
        
        var request = URLRequest(url: serverURL)
        request.setValue("permessage-deflate; client_max_window_bits", 
                        forHTTPHeaderField: "Sec-WebSocket-Extensions")
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36", 
                        forHTTPHeaderField: "User-Agent")
        request.setValue("https://web.whatsapp.com", 
                        forHTTPHeaderField: "Origin")
        
        print("WorkingWebSocket: Creating task...")
        // Create task WITHOUT delegate
        webSocketTask = urlSession.webSocketTask(with: request)
        webSocketTask?.maximumMessageSize = 10 * 1024 * 1024
        
        let initialState = webSocketTask?.state.rawValue ?? -1
        print("WorkingWebSocket: Initial state = \(initialState)")
        
        // Resume task
        print("WorkingWebSocket: Resuming task...")
        webSocketTask?.resume()
        
        // Poll state until connected or failed
        print("WorkingWebSocket: Starting poll...")
        let connected = try await pollForConnection()
        
        if connected {
            print("WorkingWebSocket: Connected successfully!")
            isConnected = true
            updateState(.connected)
            onConnectionEstablished()
            
            // Start receive loop
            startReceiveLoop()
        } else {
            print("WorkingWebSocket: Connection failed after polling")
            throw WorkingWebSocketError.connectionFailed
        }
    }
    
    /// Poll task state until connected or timeout
    private func pollForConnection(timeout: TimeInterval = 10) async throws -> Bool {
        let startTime = Date()
        var lastLoggedState = -1
        
        while Date().timeIntervalSince(startTime) < timeout {
            if let task = webSocketTask {
                let currentState = task.state
                let stateRaw = currentState.rawValue
                
                // Log state changes
                if stateRaw != lastLoggedState {
                    print("WorkingWebSocket: State changed to \(stateRaw) (after \(String(format: "%.1f", Date().timeIntervalSince(startTime)))s)")
                    lastLoggedState = stateRaw
                }
                
                // Check state - state 3 (.suspended) means running for WebSocket tasks
                if currentState == .suspended {
                    print("WorkingWebSocket: Connected! (state .suspended = 3)")
                    return true
                }
                
                if currentState == .completed || currentState == .canceling {
                    print("WorkingWebSocket: Failed (state \(stateRaw) = \(String(describing: currentState)))")
                    return false
                }
            } else {
                print("WorkingWebSocket: Task is nil!")
                return false
            }
            
            // Wait 100ms before checking again
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        
        // Timeout
        print("WorkingWebSocket: Connection timeout after \(timeout)s")
        return false
    }
    
    /// Disconnect from server
    func disconnect() {
        isRunning = false
        isConnected = false
        
        // Cancel receive task
        receiveTask?.cancel()
        receiveTask = nil
        
        // Cancel WebSocket
        webSocketTask?.cancel()
        webSocketTask = nil
        
        updateState(.disconnected)
        onConnectionClosed(nil)
    }
    
    /// Send binary data
    func send(data: Data) async throws {
        guard isConnected, let task = webSocketTask else {
            throw WorkingWebSocketError.notConnected
        }
        
        try await task.send(.data(data))
    }
    
    /// Send text
    func send(text: String) async throws {
        guard isConnected, let task = webSocketTask else {
            throw WorkingWebSocketError.notConnected
        }
        
        try await task.send(.string(text))
    }
    
    // MARK: - Private Methods
    
    private func updateState(_ newState: ConnectionState) {
        onStateChange(newState)
    }
    
    /// Start receive loop using blocking receive()
    private func startReceiveLoop() {
        // Capture the WebSocket task to avoid accessing MainActor state in detached context
        guard let wsTask = webSocketTask else { return }
        
        receiveTask = Task.detached { [weak self] in
            guard let self = self else { return }
            
            var shouldContinue = true
            while shouldContinue {
                // Check running state synchronously on MainActor
                shouldContinue = await MainActor.run { self.checkIsRunning() }
                guard shouldContinue else { break }
                
                do {
                    // This blocks until message arrives or error
                    let message = try await wsTask.receive()
                    
                    // Handle message on MainActor
                    await MainActor.run {
                        self.handleMessage(message)
                    }
                    
                } catch {
                    print("WebSocket: Receive error - \(error)")
                    
                    // Handle error on MainActor
                    await MainActor.run {
                        self.handleReceiveError(error)
                    }
                    break
                }
            }
        }
    }
    
    private func checkIsRunning() -> Bool {
        return isRunning && isConnected
    }
    
    private func handleReceiveError(_ error: Error) {
        if isRunning {
            isConnected = false
            updateState(.failed(error))
            onConnectionClosed(error)
        }
    }
    
    private func handleMessage(_ message: URLSessionWebSocketTask.Message) {
        switch message {
        case .data(let data):
            onMessageReceived(data)
        case .string(let text):
            if let data = text.data(using: .utf8) {
                onMessageReceived(data)
            }
        @unknown default:
            break
        }
    }
}

// MARK: - Errors

enum WorkingWebSocketError: LocalizedError {
    case notConnected
    case connectionFailed
    case connectionTimeout
    case alreadyConnected
    
    var errorDescription: String? {
        switch self {
        case .notConnected:
            return "WebSocket is not connected"
        case .connectionFailed:
            return "Connection failed"
        case .connectionTimeout:
            return "Connection timed out"
        case .alreadyConnected:
            return "Already connected"
        }
    }
}
