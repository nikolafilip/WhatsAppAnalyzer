import Foundation

/// Working WebSocket manager - polls state instead of using delegate
/// NOTE: NSURLSessionTask states:
///   0 = .suspended (not yet running or paused)
///   1 = .running (active and executing)
///   2 = .canceling (being cancelled)
///   3 = .completed (finished, either success or failure)
@MainActor
final class WorkingWebSocketManager {
    
    // MARK: - Properties
    
    private var webSocketTask: URLSessionWebSocketTask?
    private let urlSession: URLSession
    private let serverURL = URL(string: "wss://web.whatsapp.com/ws")!
    
    private(set) var isConnected = false
    private var isRunning = false
    private var receiveTask: Task<Void, Never>?
    
    /// Callbacks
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
    
    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 300
        self.urlSession = URLSession(configuration: config)
    }
    
    /// Establish WebSocket connection
    func connect() async throws {
        guard !isConnected && !isRunning else {
            throw WorkingWebSocketError.alreadyConnected
        }
        
        isRunning = true
        updateState(.connecting)
        print("WorkingWebSocket: Starting connection...")
        
        let url = URL(string: "wss://web.whatsapp.com/ws")!
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36", 
                        forHTTPHeaderField: "User-Agent")
        
        webSocketTask = urlSession.webSocketTask(with: request)
        
        let initialState = webSocketTask?.state
        print("WorkingWebSocket: Initial state = \(stateName(initialState)) (\(initialState?.rawValue ?? -1))")
        
        webSocketTask?.resume()
        print("WorkingWebSocket: Task resumed")
        
        // Wait for state to change to running (1) - this means connection established
        let success = try await waitForState(.running, timeout: 10)
        
        if success {
            print("WorkingWebSocket: ✅ Connection established (state = running)")
            isConnected = true
            updateState(.connected)
            onConnectionEstablished()
            
            // Small delay to ensure connection is stable before starting receive
            try? await Task.sleep(nanoseconds: 100_000_000) // 100ms
            
            print("WorkingWebSocket: Starting receive loop...")
            startReceiveLoop()
        } else {
            print("WorkingWebSocket: ❌ Failed to reach running state")
            isRunning = false
            throw WorkingWebSocketError.connectionFailed
        }
    }
    
    /// Wait for specific state
    private func waitForState(_ targetState: URLSessionTask.State, timeout: TimeInterval) async throws -> Bool {
        let startTime = Date()
        var lastState: URLSessionTask.State?
        
        while Date().timeIntervalSince(startTime) < timeout {
            guard let task = webSocketTask else {
                print("WorkingWebSocket: Task is nil")
                return false
            }
            
            let currentState = task.state
            
            // Log state changes
            if currentState != lastState {
                print("WorkingWebSocket: State = \(stateName(currentState)) (\(currentState.rawValue)) after \(String(format: "%.1f", Date().timeIntervalSince(startTime)))s")
                lastState = currentState
            }
            
            // Check if we reached target state
            if currentState == targetState {
                return true
            }
            
            // Check for failure states
            if currentState == .completed {
                print("WorkingWebSocket: Task completed (likely failed)")
                return false
            }
            
            if currentState == .canceling {
                print("WorkingWebSocket: Task is canceling")
                return false
            }
            
            try await Task.sleep(nanoseconds: 50_000_000) // 50ms
        }
        
        print("WorkingWebSocket: Timeout waiting for state")
        return false
    }
    
    private func stateName(_ state: URLSessionTask.State?) -> String {
        guard let state = state else { return "nil" }
        switch state {
        case .suspended: return "suspended"
        case .running: return "running"
        case .canceling: return "canceling"
        case .completed: return "completed"
        @unknown default: return "unknown"
        }
    }
    
    func disconnect() {
        print("WorkingWebSocket: Disconnecting...")
        isRunning = false
        isConnected = false
        receiveTask?.cancel()
        receiveTask = nil
        webSocketTask?.cancel()
        webSocketTask = nil
        updateState(.disconnected)
        onConnectionClosed(nil)
    }
    
    func send(data: Data) async throws {
        guard isConnected, let task = webSocketTask else {
            throw WorkingWebSocketError.notConnected
        }
        try await task.send(.data(data))
    }
    
    func send(text: String) async throws {
        guard isConnected, let task = webSocketTask else {
            throw WorkingWebSocketError.notConnected
        }
        try await task.send(.string(text))
    }
    
    private func updateState(_ newState: ConnectionState) {
        onStateChange(newState)
    }
    
    private func startReceiveLoop() {
        print("WorkingWebSocket: Creating receive task...")
        
        // Capture the task reference before entering detached task
        guard let wsTask = webSocketTask else {
            print("WorkingWebSocket: ❌ Cannot start receive loop - no webSocketTask")
            return
        }
        
        let capturedTask = wsTask
        
        receiveTask = Task.detached { [weak self] in
            print("WorkingWebSocket: Receive loop started")
            
            while let self = self, await self.checkIsRunning() {
                do {
                    print("WorkingWebSocket: Waiting for message...")
                    let message = try await capturedTask.receive()
                    print("WorkingWebSocket: 📨 Message received!")
                    
                    await MainActor.run {
                        self.handleMessage(message)
                    }
                } catch {
                    print("WorkingWebSocket: ❌ Receive error: \(error)")
                    
                    await MainActor.run {
                        self.handleReceiveError(error)
                    }
                    break
                }
            }
            
            print("WorkingWebSocket: Receive loop ended")
        }
    }
    
    private func checkIsRunning() -> Bool {
        isRunning && isConnected
    }
    
    private func handleMessage(_ message: URLSessionWebSocketTask.Message) {
        switch message {
        case .data(let data):
            print("WorkingWebSocket: Received data (\(data.count) bytes)")
            onMessageReceived(data)
        case .string(let text):
            print("WorkingWebSocket: Received text (\(text.count) chars)")
            if let data = text.data(using: .utf8) {
                onMessageReceived(data)
            }
        @unknown default:
            print("WorkingWebSocket: Received unknown message type")
        }
    }
    
    private func handleReceiveError(_ error: Error) {
        print("WorkingWebSocket: Handling receive error - \(error.localizedDescription)")
        
        // Only close connection if we're still supposed to be running
        if isRunning {
            print("WorkingWebSocket: Connection lost due to receive error")
            isConnected = false
            isRunning = false
            updateState(.failed(error))
            onConnectionClosed(error)
        }
    }
}

enum WorkingWebSocketError: LocalizedError {
    case notConnected
    case connectionFailed
    case connectionTimeout
    case alreadyConnected
    
    var errorDescription: String? {
        switch self {
        case .notConnected: return "WebSocket is not connected"
        case .connectionFailed: return "Connection failed"
        case .connectionTimeout: return "Connection timed out"
        case .alreadyConnected: return "Already connected"
        }
    }
}
