import Foundation
import SwiftUI

/// Test if connection stays alive without receive loop
struct ConnectionStabilityTestView: View {
    @State private var status = "Ready"
    @State private var logs: [String] = []
    @State private var isConnected = false
    @State private var webSocketTask: URLSessionWebSocketTask?
    @State private var keepAliveTask: Task<Void, Never>?
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Connection Stability Test")
                .font(.title)
            
            Text(status)
                .font(.headline)
                .foregroundColor(statusColor)
            
            HStack(spacing: 12) {
                Button(isConnected ? "Connected" : "Connect") {
                    if !isConnected {
                        connect()
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isConnected)
                
                Button("Disconnect") {
                    disconnect()
                }
                .buttonStyle(.bordered)
                .disabled(!isConnected)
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
        if isConnected { return .green }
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
        status = "Connecting..."
        logs = []
        
        Task {
            let url = URL(string: "wss://web.whatsapp.com/ws")!
            var request = URLRequest(url: url)
            request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36", 
                            forHTTPHeaderField: "User-Agent")
            
            let session = URLSession(configuration: .default)
            let task = session.webSocketTask(with: request)
            
            log("Task created")
            
            task.resume()
            log("Task resumed")
            
            // Wait for connection
            var connected = false
            for i in 0..<100 {
                try? await Task.sleep(nanoseconds: 50_000_000) // 50ms
                
                if i % 20 == 0 { // Log every second
                    log("State check \(i/20)s: \(task.state.rawValue)")
                }
                
                if task.state == .running {
                    log("✅ Connected! State = running")
                    connected = true
                    break
                }
                
                if task.state == .completed || task.state == .canceling {
                    log("❌ Failed early (state \(task.state.rawValue))")
                    break
                }
            }
            
            guard connected else {
                log("Failed to connect")
                status = "Failed"
                return
            }
            
            webSocketTask = task
            isConnected = true
            status = "Connected - NO receive loop"
            
            // Start a keepalive check without calling receive()
            keepAliveTask = Task {
                var seconds = 0
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
                    seconds += 1
                    
                    let currentState = task.state
                    if currentState == .running {
                        if seconds % 5 == 0 { // Log every 5 seconds
                            log("Still connected after \(seconds)s (state = \(currentState.rawValue))")
                        }
                    } else {
                        log("❌ Connection lost after \(seconds)s (state = \(currentState.rawValue))")
                        await MainActor.run {
                            isConnected = false
                            status = "Connection lost"
                        }
                        break
                    }
                }
            }
        }
    }
    
    private func disconnect() {
        keepAliveTask?.cancel()
        keepAliveTask = nil
        
        webSocketTask?.cancel()
        webSocketTask = nil
        
        isConnected = false
        status = "Disconnected"
        log("Disconnected by user")
    }
}

#Preview {
    ConnectionStabilityTestView()
}
