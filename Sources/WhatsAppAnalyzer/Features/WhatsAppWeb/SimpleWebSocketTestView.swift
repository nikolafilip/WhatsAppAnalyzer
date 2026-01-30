import Foundation
import SwiftUI

/// Simple WebSocket test using the exact same approach as diagnostics
struct SimpleWebSocketTestView: View {
    @State private var status = "Ready to test"
    @State private var logs: [String] = []
    @State private var isTesting = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Simple WebSocket Test")
                .font(.title)
            
            Text(status)
                .font(.headline)
                .foregroundColor(statusColor)
            
            Button(isTesting ? "Testing..." : "Test Connection") {
                testConnection()
            }
            .buttonStyle(.borderedProminent)
            .disabled(isTesting)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(logs.reversed(), id: \.self) { log in
                        Text(log)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(height: 200)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
        }
        .padding()
        .frame(width: 400, height: 400)
    }
    
    private var statusColor: Color {
        if status.contains("Connected") { return .green }
        if status.contains("Failed") { return .red }
        return .orange
    }
    
    private func log(_ message: String) {
        logs.append("[\(Date().formatted(date: .omitted, time: .standard))] \(message)")
        print(message)
    }
    
    private func testConnection() {
        isTesting = true
        status = "Connecting..."
        logs = []
        
        Task {
            do {
                log("Starting connection test...")
                
                let url = URL(string: "wss://web.whatsapp.com/ws")!
                var request = URLRequest(url: url)
                request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36", 
                                forHTTPHeaderField: "User-Agent")
                
                let session = URLSession(configuration: .default)
                let task = session.webSocketTask(with: request)
                
                // Use completion handler approach like diagnostics
                var connectionSucceeded = false
                var connectionFailed = false
                var errorDescription: String?
                
                // Start a timer to check state
                task.resume()
                log("Task resumed")
                
                // Wait and check state multiple times
                for i in 0..<30 { // 3 seconds total
                    try await Task.sleep(nanoseconds: 100_000_000) // 100ms
                    
                    let state = task.state
                    log("Check \(i): state = \(state.rawValue)")
                    
                    if state == .completed {
                        connectionSucceeded = true
                        break
                    }
                    
                    // Try to receive a message (this will fail if not connected)
                    if i == 10 { // After 1 second
                        log("Attempting to receive...")
                        do {
                            // This will block until message or error
                            Task {
                                do {
                                    let _ = try await task.receive()
                                    log("Received message!")
                                } catch {
                                    log("Receive error: \(error.localizedDescription)")
                                    connectionFailed = true
                                    errorDescription = error.localizedDescription
                                }
                            }
                        }
                    }
                }
                
                if connectionFailed {
                    status = "Failed: \(errorDescription ?? "Unknown error")"
                } else if connectionSucceeded {
                    status = "Connected!"
                } else {
                    status = "Timeout - State: \(task.state.rawValue)"
                }
                
                task.cancel()
                
            } catch {
                log("Test error: \(error)")
                status = "Error: \(error.localizedDescription)"
            }
            
            isTesting = false
        }
    }
}

#Preview {
    SimpleWebSocketTestView()
}
