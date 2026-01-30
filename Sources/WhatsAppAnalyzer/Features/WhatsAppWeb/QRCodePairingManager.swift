import Foundation
import CoreImage
import CoreImage.CIFilterBuiltins
import UniformTypeIdentifiers

/// Manages QR code generation and display for WhatsApp Web pairing
final class QRCodePairingManager {
    // MARK: - Properties
    
    @Published private(set) var qrCodeImage: NSImage?
    @Published private(set) var pairingState: PairingState = .idle
    @Published private(set) var pairingInfo: PairingInfo?
    
    private let context = CIContext()
    private let filter = CIFilter.qrCodeGenerator()
    
    var onPairingCompleted: ((PairingCredentials) -> Void)?
    var onPairingFailed: ((Error) -> Void)?
    var onQRCodeScanned: (() -> Void)?
    
    struct PairingInfo {
        let clientId: String
        let publicKey: String
        let serverRef: String
    }
    
    enum PairingState: Equatable {
        case idle
        case generating
        case awaitingScan
        case scanning
        case authenticating
        case completed
        case failed(String)
        
        var description: String {
            switch self {
            case .idle:
                return "Ready to pair"
            case .generating:
                return "Generating QR code..."
            case .awaitingScan:
                return "Scan QR code with WhatsApp on your phone"
            case .scanning:
                return "QR code scanned, completing authentication..."
            case .authenticating:
                return "Authenticating with WhatsApp servers..."
            case .completed:
                return "Successfully paired!"
            case .failed(let reason):
                return "Pairing failed: \(reason)"
            }
        }
    }
    
    struct PairingCredentials {
        let clientId: String
        let serverToken: String
        let clientToken: String
        let encKey: Data
        let macKey: Data
    }
    
    // MARK: - QR Code Generation
    
    /// Generate QR code for pairing
    func generateQRCode(clientId: String, publicKey: Data, serverRef: String) -> NSImage? {
        pairingState = .generating
        
        // Format: ref,publicKeyBase64,clientId
        let publicKeyBase64 = publicKey.base64EncodedString()
        let qrContent = "\(serverRef),\(publicKeyBase64),\(clientId)"
        
        // Store pairing info
        pairingInfo = PairingInfo(
            clientId: clientId,
            publicKey: publicKeyBase64,
            serverRef: serverRef
        )
        
        // Generate QR code image
        guard let qrImage = createQRCodeImage(from: qrContent) else {
            pairingState = .failed("Failed to generate QR code")
            return nil
        }
        
        qrCodeImage = qrImage
        pairingState = .awaitingScan
        
        return qrImage
    }
    
    /// Create QR code NSImage from string
    private func createQRCodeImage(from string: String) -> NSImage? {
        guard let data = string.data(using: .isoLatin1) else { return nil }
        
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("Q", forKey: "inputCorrectionLevel") // High error correction
        
        guard let outputImage = filter.outputImage else { return nil }
        
        // Scale up the QR code
        let transform = CGAffineTransform(scaleX: 10, y: 10)
        let scaledImage = outputImage.transformed(by: transform)
        
        // Convert to NSImage
        guard let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) else {
            return nil
        }
        
        let size = NSSize(width: scaledImage.extent.width, height: scaledImage.extent.height)
        let nsImage = NSImage(cgImage: cgImage, size: size)
        
        return nsImage
    }
    
    // MARK: - Pairing Response Handling
    
    /// Handle successful pairing response from server
    func handlePairingResponse(_ response: PairingResponse) {
        pairingState = .authenticating
        
        // Validate response
        guard response.status == "200" || response.status == "OK" else {
            pairingState = .failed("Server rejected pairing")
            onPairingFailed?(PairingError.serverRejection)
            return
        }
        
        // Create credentials from response
        let credentials = PairingCredentials(
            clientId: response.clientId,
            serverToken: response.serverToken,
            clientToken: response.clientToken,
            encKey: response.encKey,
            macKey: response.macKey
        )
        
        pairingState = .completed
        onPairingCompleted?(credentials)
    }
    
    /// Handle QR code scanned (from server notification)
    func markQRCodeScanned() {
        guard pairingState == .awaitingScan else { return }
        
        pairingState = .scanning
        onQRCodeScanned?()
    }
    
    // MARK: - Reset
    
    func reset() {
        qrCodeImage = nil
        pairingState = .idle
        pairingInfo = nil
    }
}

// MARK: - Pairing Response Structure

struct PairingResponse {
    let status: String
    let clientId: String
    let serverToken: String
    let clientToken: String
    let encKey: Data
    let macKey: Data
    let serverPublicKey: Data
}

// MARK: - Errors

enum PairingError: LocalizedError {
    case serverRejection
    case timeout
    case invalidResponse
    case qrGenerationFailed
    
    var errorDescription: String? {
        switch self {
        case .serverRejection:
            return "Server rejected the pairing request"
        case .timeout:
            return "Pairing timed out. Please try again."
        case .invalidResponse:
            return "Invalid response from server"
        case .qrGenerationFailed:
            return "Failed to generate QR code"
        }
    }
}

// MARK: - QR Code View

import SwiftUI

struct QRCodeView: View {
    let image: NSImage?
    let size: CGFloat
    
    var body: some View {
        Group {
            if let image = image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.none)
                    .frame(width: size, height: size)
                    .background(Color.white)
                    .cornerRadius(8)
            } else {
                Rectangle()
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: size, height: size)
                    .cornerRadius(8)
                    .overlay(
                        ProgressView()
                    )
            }
        }
    }
}
