import Foundation
import SwiftUI

/// Working WebSocket implementation WITHOUT delegate
struct WorkingWebSocketTestView: View {
    @State private var status = "Ready"
    @State private var logs: [String] = []
    @State private var isConnected = false
    private var webSocketTask: URLSessionWebSocketTask?
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Working WebSocket (No Delegate)")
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
            
            // NO DELEGATE - just use the task directly
            let session = URLSession(configuration: .default)
            let task = session.webSocketTask(with: request)
            
            log("Task created, state = \(task.state.rawValue)")
            
            task.resume()
            log("Task resumed")
            
            // Wait and poll state (like diagnostics)
            var connected = false
            for i in 0..<50 { // 5 seconds
                try? await Task.sleep(nanoseconds: 100_000_000)
                
                let state = task.state
                if i % 10 == 0 { // Log every second
                    log("Check \(i/10)s: state = \(state.rawValue)")
                }
                
                if state == .completed {
                    // Task is running/connected!
                    log("✅ Task is running! (state 3)")
                    connected = true
                    break
                }
                
                if state == .completed || state == .canceling {
                    log("❌ Task failed or cancelled (state \(state.rawValue))")
                    break
                }
            }
            
            await MainActor.run {
                if connected {
                    isConnected = true
                    status = "Connected (state polling)"
                } else {
                    status = "Failed to connect"
                }
            }
        }
    }
    
    private func disconnect() {
        // Just reset state
        isConnected = false
        status = "Disconnected"
        log("Disconnected")
    }
}

#Preview {
    WorkingWebSocketTestView()
}
