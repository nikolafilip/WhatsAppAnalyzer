import SwiftUI

/// Diagnostic view for testing WhatsApp Web connectivity
struct ConnectionDiagnosticsView: View {
    @State private var results: [DiagnosticResult] = []
    @State private var isRunning = false
    @State private var statusMessage = "Click 'Run Diagnostics' to test connectivity"
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            headerView
            
            // Status
            statusView
            
            // Run button
            Button(action: runDiagnostics) {
                if isRunning {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle())
                        .scaleEffect(1.5)
                } else {
                    Text("Run Diagnostics")
                        .font(.headline)
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(isRunning)
            .frame(width: 150, height: 50)
            
            // Results
            resultsView
            
            Spacer()
        }
        .padding()
        .frame(minWidth: 600, minHeight: 500)
    }
    
    private var headerView: some View {
        VStack(spacing: 8) {
            Image(systemName: "stethoscope")
                .font(.system(size: 40))
                .foregroundColor(.blue)
            
            Text("Connection Diagnostics")
                .font(.title)
                .fontWeight(.bold)
            
            Text("Test connectivity to WhatsApp servers")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
    
    private var statusView: some View {
        Text(statusMessage)
            .font(.headline)
            .foregroundColor(statusColor)
            .padding()
            .background(Color(.controlBackgroundColor))
            .cornerRadius(8)
    }
    
    private var statusColor: Color {
        if isRunning {
            return .orange
        } else if results.isEmpty {
            return .secondary
        } else {
            let allSuccess = results.allSatisfy { $0.status == .success }
            return allSuccess ? .green : .red
        }
    }
    
    private var resultsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Test Results")
                .font(.headline)
            
            if results.isEmpty {
                Text("No tests run yet")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(results) { result in
                            DiagnosticResultRow(result: result)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .cornerRadius(8)
    }
    
    private func runDiagnostics() {
        isRunning = true
        results = []
        statusMessage = "Running diagnostics..."
        
        Task {
            let diagnosticResults = await ConnectionDiagnostics.runDiagnostics()
            
            await MainActor.run {
                results = diagnosticResults
                isRunning = false
                
                let successCount = results.filter { $0.status == .success }.count
                let totalCount = results.count
                statusMessage = "Completed: \(successCount)/\(totalCount) tests passed"
            }
        }
    }
}

struct DiagnosticResultRow: View {
    let result: DiagnosticResult
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Status icon
            Text(result.status.icon)
                .font(.title2)
            
            // Test details
            VStack(alignment: .leading, spacing: 4) {
                Text(result.name)
                    .font(.headline)
                
                Text(result.details)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ConnectionDiagnosticsView()
}
