import Foundation
import SwiftUI

/// Test WebSocket with delegate callbacks (like full client)
struct DelegateWebSocketTestView: View {
    @State private var status = "Ready"
    @State private var logs: [String] = []
    @State private var isTesting = false
    @StateObject private var tester = DelegateTester()
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Delegate WebSocket Test")
                .font(.title)
            
            Text(status)
                .font(.headline)
                .foregroundColor(statusColor)
            
            HStack(spacing: 12) {
                Button(isTesting ? "Testing..." : "Connect") {
                    connect()
                }
                .buttonStyle(.borderedProminent)
                .disabled(isTesting)
                
                Button("Disconnect") {
                    disconnect()
                }
                .buttonStyle(.bordered)
            }
            
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(logs.reversed(), id: \.self) { log in
                        Text(log)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(height: 250)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
        }
        .padding()
        .frame(width: 450, height: 450)
    }
    
    private var statusColor: Color {
        if status.contains("Connected") { return .green }
        if status.contains("Failed") { return .red }
        return .orange
    }
    
    private func log(_ message: String) {
        let timestamp = Date().formatted(date: .omitted, time: .standard)
        let entry = "[\(timestamp)] \(message)"
        logs.append(entry)
        print(entry)
    }
    
    private func connect() {
        isTesting = true
        status = "Connecting..."
        logs = []
        
        Task {
            do {
                log("Starting delegate test...")
                try await tester.connect(
                    onOpen: {
                        log("✅ WebSocket OPENED!")
                        status = "Connected!"
                        isTesting = false
                    },
                    onClose: { error in
                        if let error = error {
                            log("❌ WebSocket CLOSED: \(error.localizedDescription)")
                            status = "Failed: \(error.localizedDescription)"
                        } else {
                            log("WebSocket closed normally")
                            status = "Disconnected"
                        }
                        isTesting = false
                    }
                )
                log("Connect call completed")
            } catch {
                log("❌ Connect failed: \(error.localizedDescription)")
                status = "Failed: \(error.localizedDescription)"
                isTesting = false
            }
        }
    }
    
    private func disconnect() {
        tester.disconnect()
        log("Disconnected by user")
        status = "Disconnected"
    }
}

/// Tester class that uses delegate pattern
@MainActor
class DelegateTester: NSObject, ObservableObject {
    private var webSocketTask: URLSessionWebSocketTask?
    private var onOpenCallback: (() -> Void)?
    private var onCloseCallback: ((Error?) -> Void)?
    
    func connect(
        onOpen: @escaping () -> Void,
        onClose: @escaping (Error?) -> Void
    ) async throws {
        self.onOpenCallback = onOpen
        self.onCloseCallback = onClose
        
        let url = URL(string: "wss://web.whatsapp.com/ws")!
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36", 
                        forHTTPHeaderField: "User-Agent")
        
        let session = URLSession(configuration: .default)
        let task = session.webSocketTask(with: request)
        
        // Set delegate on MainActor
        task.delegate = self
        
        print("DelegateTester: Task created, state = \(task.state.rawValue)")
        
        // Resume
        task.resume()
        print("DelegateTester: Task resumed")
        
        self.webSocketTask = task
        
        // Wait for up to 5 seconds
        try await Task.sleep(nanoseconds: 5_000_000_000) // 5 seconds
        
        print("DelegateTester: Wait completed, final state = \(task.state.rawValue)")
    }
    
    func disconnect() {
        webSocketTask?.cancel()
        webSocketTask = nil
    }
}

extension DelegateTester: URLSessionWebSocketDelegate {
    nonisolated func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didOpenWithProtocol protocol: String?
    ) {
        print("DELEGATE: didOpenWithProtocol called!")
        Task { @MainActor in
            self.onOpenCallback?()
        }
    }
    
    nonisolated func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        print("DELEGATE: didCompleteWithError called: \(error?.localizedDescription ?? "none")")
        Task { @MainActor in
            self.onCloseCallback?(error)
        }
    }
    
    nonisolated func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didCloseWith closeCode: URLSessionWebSocketTask.CloseCode,
        reason: Data?
    ) {
        print("DELEGATE: didCloseWith called, code = \(closeCode.rawValue)")
    }
}

#Preview {
    DelegateWebSocketTestView()
}
