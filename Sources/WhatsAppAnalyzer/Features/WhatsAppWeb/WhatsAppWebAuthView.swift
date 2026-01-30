import SwiftUI

/// UI for WhatsApp Web QR code authentication
struct WhatsAppWebAuthView: View {
    @StateObject private var client = WhatsAppWebClient()
    @State private var showQRCode = false
    @State private var animationPhase = 0
    
    var body: some View {
        VStack(spacing: 24) {
            // Header
            headerView
            
            // Status Indicator
            statusView
            
            Divider()
                .padding(.horizontal)
            
            // QR Code or Placeholder
            qrCodeSection
            
            // Action Buttons
            actionButtons
            
            // Debug Info (Phase 1)
            if case .failed = client.connectionState {
                debugInfoView
            }
        }
        .padding()
        .frame(minWidth: 400, minHeight: 500)
        .background(Color(NSColor.windowBackgroundColor))
        .onChange(of: client.connectionState) { oldState, newState in
            handleStateChange(newState)
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        VStack(spacing: 8) {
            Image(systemName: "message.circle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.green)
            
            Text("WhatsApp Web")
                .font(.title)
                .fontWeight(.semibold)
            
            Text("Connect to WhatsApp on your phone")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
    
    private var statusView: some View {
        HStack(spacing: 12) {
            statusIndicator
            
            Text(client.connectionState.description)
                .font(.headline)
                .foregroundStyle(statusColor)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(statusColor.opacity(0.1))
        .clipShape(Capsule())
    }
    
    private var statusIndicator: some View {
        Circle()
            .fill(statusColor)
            .frame(width: 12, height: 12)
            .overlay(
                Circle()
                    .stroke(statusColor, lineWidth: 2)
                    .scaleEffect(animationPhase == 1 ? 1.5 : 1.0)
                    .opacity(animationPhase == 1 ? 0 : 1)
            )
            .animation(.easeInOut(duration: 1).repeatForever(autoreverses: false), value: animationPhase)
            .onAppear {
                if case .connecting = client.connectionState {
                    animationPhase = 1
                }
            }
    }
    
    private var statusColor: Color {
        switch client.connectionState {
        case .disconnected:
            return .gray
        case .connecting:
            return .orange
        case .authenticating:
            return .blue
        case .connected:
            return .green
        case .awaitingQRScan:
            return .blue
        case .failed(_):
            return .red
        }
    }
    
    @ViewBuilder
    private var qrCodeSection: some View {
        switch client.connectionState {
        case .authenticating:
            qrCodePlaceholder
        case .connected:
            connectedView
        default:
            emptyStateView
        }
    }
    
    private var qrCodePlaceholder: some View {
        VStack(spacing: 16) {
            // QR Code Placeholder Box
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
                .frame(width: 220, height: 220)
                .overlay(
                    VStack(spacing: 8) {
                        Image(systemName: "qrcode")
                            .font(.system(size: 64))
                            .foregroundStyle(.secondary)
                        
                        Text("QR Code")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.blue, lineWidth: 2)
                        .opacity(0.5)
                )
            
            // Instructions
            VStack(spacing: 4) {
                Text("Scan with your phone")
                    .font(.headline)
                
                Text("Open WhatsApp → Settings → Linked Devices")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
    }
    
    private var connectedView: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(.green)
            
            Text("Connected!")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Your messages will appear here")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "iphone.and.arrow.forward")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)
            
            Text("Click Connect to start")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
        .frame(height: 220)
        .padding()
    }
    
    private var actionButtons: some View {
        HStack(spacing: 16) {
            Button {
                Task {
                    await client.connect()
                }
            } label: {
                Label("Connect", systemImage: "link")
                    .frame(minWidth: 120)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .disabled(client.connectionState != .disconnected)
            
            Button {
                client.disconnect()
            } label: {
                Label("Disconnect", systemImage: "xmark.circle")
                    .frame(minWidth: 120)
            }
            .buttonStyle(.bordered)
            .disabled(client.connectionState == .disconnected)
        }
        .padding(.top, 8)
    }
    
    private var debugInfoView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Debug Information")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            
            if let error = client.lastError {
                Text("Error: \(error)")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .textSelection(.enabled)
            }
            
            // Phase 1: Show state for debugging
            Text("State: \(String(describing: client.connectionState))")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.red.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
    
    // MARK: - Methods
    
    private func handleStateChange(_ state: WhatsAppWebClient.ConnectionState) {
        switch state {
        case .connecting:
            withAnimation {
                animationPhase = 1
            }
        case .awaitingQRScan, .authenticating, .connected, .disconnected, .failed(_):
            withAnimation {
                animationPhase = 0
            }
        }
    }
}

// MARK: - Preview

#Preview("Disconnected") {
    WhatsAppWebAuthView()
}

#Preview("Connecting") {
    let view = WhatsAppWebAuthView()
    // Note: In actual preview, we'd need to inject state
    return view
}
