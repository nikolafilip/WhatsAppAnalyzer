import Foundation

/// Diagnostic tool for testing WhatsApp Web connectivity
final class ConnectionDiagnostics {
    
    static func runDiagnostics() async -> [DiagnosticResult] {
        var results: [DiagnosticResult] = []
        
        // Test 1: Basic DNS resolution
        results.append(await testDNSResolution())
        
        // Test 2: HTTPS connection (not WebSocket)
        results.append(await testHTTPSConnection())
        
        // Test 3: WebSocket connection with minimal headers
        results.append(await testWebSocketMinimal())
        
        // Test 4: WebSocket with browser headers
        results.append(await testWebSocketWithHeaders())
        
        return results
    }
    
    static func testDNSResolution() async -> DiagnosticResult {
        let host = "web.whatsapp.com"
        
        do {
            let url = URL(string: "https://\(host)")!
            let (_, response) = try await URLSession.shared.data(from: url)
            
            if let httpResponse = response as? HTTPURLResponse {
                return DiagnosticResult(
                    name: "DNS Resolution",
                    status: .success,
                    details: "Resolved to \(httpResponse.url?.host ?? "unknown") - Status: \(httpResponse.statusCode)"
                )
            }
            
            return DiagnosticResult(
                name: "DNS Resolution",
                status: .success,
                details: "Host resolved successfully"
            )
        } catch {
            return DiagnosticResult(
                name: "DNS Resolution",
                status: .failed,
                details: "Failed: \(error.localizedDescription)"
            )
        }
    }
    
    static func testHTTPSConnection() async -> DiagnosticResult {
        let url = URL(string: "https://web.whatsapp.com")!
        
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36", 
                        forHTTPHeaderField: "User-Agent")
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                let status = httpResponse.statusCode
                if status == 200 || status == 302 {
                    return DiagnosticResult(
                        name: "HTTPS Connection",
                        status: .success,
                        details: "Connected - Status \(status), Headers: \(httpResponse.allHeaderFields.keys.count) received"
                    )
                } else {
                    return DiagnosticResult(
                        name: "HTTPS Connection",
                        status: .warning,
                        details: "Connected but got status \(status)"
                    )
                }
            }
            
            return DiagnosticResult(
                name: "HTTPS Connection",
                status: .warning,
                details: "Connected but no HTTP response"
            )
        } catch {
            return DiagnosticResult(
                name: "HTTPS Connection",
                status: .failed,
                details: "Failed: \(error.localizedDescription)"
            )
        }
    }
    
    static func testWebSocketMinimal() async -> DiagnosticResult {
        let url = URL(string: "wss://web.whatsapp.com/ws")!
        
        let session = URLSession(configuration: .default)
        let task = session.webSocketTask(with: url)
        
        do {
            try await withTimeout(seconds: 5) {
                try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                    task.resume()
                    
                    // Wait a bit then check state
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        if task.state == .completed {
                            continuation.resume()
                        } else {
                            task.cancel()
                            continuation.resume(throwing: NSError(domain: "WebSocket", code: -1, userInfo: [NSLocalizedDescriptionKey: "Connection failed or rejected"]))
                        }
                    }
                }
            }
            
            return DiagnosticResult(
                name: "WebSocket (Minimal)",
                status: .success,
                details: "Connected with minimal headers"
            )
        } catch {
            return DiagnosticResult(
                name: "WebSocket (Minimal)",
                status: .failed,
                details: "Failed: \(error.localizedDescription)"
            )
        }
    }
    
    static func testWebSocketWithHeaders() async -> DiagnosticResult {
        let url = URL(string: "wss://web.whatsapp.com/ws")!
        
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36", 
                        forHTTPHeaderField: "User-Agent")
        request.setValue("https://web.whatsapp.com", 
                        forHTTPHeaderField: "Origin")
        request.setValue("permessage-deflate; client_max_window_bits", 
                        forHTTPHeaderField: "Sec-WebSocket-Extensions")
        
        let session = URLSession(configuration: .default)
        let task = session.webSocketTask(with: request)
        
        do {
            try await withTimeout(seconds: 5) {
                try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                    var didComplete = false
                    
                    task.resume()
                    
                    // Success handler
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        if !didComplete {
                            didComplete = true
                            if task.state == .completed || task.state == .suspended {
                                continuation.resume()
                            } else {
                                task.cancel()
                                continuation.resume(throwing: NSError(domain: "WebSocket", code: -1, userInfo: [NSLocalizedDescriptionKey: "Connection rejected (state: \(task.state))"]))
                            }
                        }
                    }
                }
            }
            
            return DiagnosticResult(
                name: "WebSocket (With Headers)",
                status: .success,
                details: "Connected with browser headers"
            )
        } catch {
            return DiagnosticResult(
                name: "WebSocket (With Headers)",
                status: .failed,
                details: "Failed: \(error.localizedDescription)"
            )
        }
    }
    
    static func withTimeout<T: Sendable>(seconds: TimeInterval, operation: @escaping @Sendable () async throws -> T) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask {
                try await operation()
            }
            
            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                throw NSError(domain: "Timeout", code: -1, userInfo: [NSLocalizedDescriptionKey: "Operation timed out after \(seconds)s"])
            }
            
            let result = try await group.next()!
            group.cancelAll()
            return result
        }
    }
}

struct DiagnosticResult: Identifiable {
    let id = UUID()
    let name: String
    let status: DiagnosticStatus
    let details: String
    let timestamp = Date()
    
    enum DiagnosticStatus {
        case success
        case warning
        case failed
        
        var icon: String {
            switch self {
            case .success: return "✅"
            case .warning: return "⚠️"
            case .failed: return "❌"
            }
        }
        
        var color: String {
            switch self {
            case .success: return "green"
            case .warning: return "yellow"
            case .failed: return "red"
            }
        }
    }
}
