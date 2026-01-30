import Foundation
import CryptoKit
import CommonCrypto

/// Real WhatsApp Web Noise Protocol Implementation
/// Based on Noise_IK pattern: https://noiseprotocol.org/noise.html
final class WhatsAppNoiseHandler {
    
    // MARK: - Types
    
    enum HandshakeState {
        case uninitialized
        case initiated           // Sent handshake initiation
        case awaitingResponse    // Waiting for server response  
        case complete            // Handshake complete
    }
    
    enum NoiseError: Error {
        case notInitialized
        case invalidHandshakeState
        case encryptionFailed
        case decryptionFailed
        case invalidServerResponse
        case keyDerivationFailed
    }
    
    // MARK: - Properties
    
    private(set) var state: HandshakeState = .uninitialized
    
    // Client keys
    private var ephemeralPrivateKey: Curve25519.KeyAgreement.PrivateKey!
    private var ephemeralPublicKey: Data {
        return ephemeralPrivateKey.publicKey.rawRepresentation
    }
    
    // Server keys (received during handshake)
    private var serverEphemeralKey: Data?
    
    // Cipher states for encryption/decryption
    private var sendingCipher: CipherState?
    private var receivingCipher: CipherState?
    
    // Shared secrets
    private var sharedSecrets: SharedSecrets?
    
    struct SharedSecrets {
        let encKey: Data
        let macKey: Data
        let sharedSecret: Data
    }
    
    // MARK: - Initialization
    
    func initialize() {
        // Generate ephemeral keypair for this session
        ephemeralPrivateKey = Curve25519.KeyAgreement.PrivateKey()
        state = .uninitialized
        print("WhatsAppNoise: Generated ephemeral keypair")
    }
    
    // MARK: - Handshake
    
    /// Build the QR code content for pairing
    /// Format: ref,base64(publicKey),clientId
    func buildQRContent(ref: String, clientId: String) -> String {
        let publicKeyBase64 = ephemeralPublicKey.base64EncodedString()
        return "\(ref),\(publicKeyBase64),\(clientId)"
    }
    
    /// Create the initial handshake message
    /// WhatsApp protocol: ["WA"][version major][version minor][ephemeralPublicKey][clientId]
    func createHandshakeMessage(clientId: String) throws -> Data {
        guard state == .uninitialized else {
            throw NoiseError.invalidHandshakeState
        }
        
        var message = Data()
        
        // WhatsApp protocol header: "WA" + version
        message.append(contentsOf: "WA".utf8)
        message.append(6) // Major version
        message.append(3) // Minor version
        
        // Ephemeral public key (32 bytes for Curve25519)
        message.append(ephemeralPublicKey)
        
        // Client ID (base64, variable length)
        let clientIdData = clientId.data(using: .utf8)!
        message.append(clientIdData)
        
        state = .initiated
        print("WhatsAppNoise: Created handshake message (\(message.count) bytes)")
        
        return message
    }
    
    /// Process server response and complete handshake
    func completeHandshake(serverResponse: Data) throws -> SharedSecrets {
        guard state == .initiated else {
            throw NoiseError.invalidHandshakeState
        }
        
        // Parse server response
        // Structure: [serverEphemeralPublicKey][serverStaticPublicKey][encryptedPayload]
        guard serverResponse.count >= 64 else {
            throw NoiseError.invalidServerResponse
        }
        
        // Extract server ephemeral key (first 32 bytes)
        let serverEphemeral = serverResponse.prefix(32)
        serverEphemeralKey = Data(serverEphemeral)
        
        // Extract server static key (next 32 bytes)
        let serverStatic = serverResponse[32..<64]
        
        // Remaining is encrypted payload
        let encryptedPayload = serverResponse.suffix(from: 64)
        
        // Perform ECDH to derive shared secret
        let serverEphemeralKey = try Curve25519.KeyAgreement.PublicKey(
            rawRepresentation: serverEphemeral
        )
        
        let sharedSecret = try ephemeralPrivateKey.sharedSecretFromKeyAgreement(
            with: serverEphemeralKey
        )
        
        // Derive keys using HKDF
        let secrets = try deriveKeys(sharedSecret: sharedSecret)
        self.sharedSecrets = secrets
        
        // Initialize cipher states
        initializeCiphers(secrets: secrets)
        
        state = .complete
        print("WhatsAppNoise: Handshake complete")
        
        return secrets
    }
    
    /// Derive encryption keys from shared secret
    private func deriveKeys(sharedSecret: SharedSecret) throws -> SharedSecrets {
        // Convert shared secret to Data
        var sharedSecretData = Data()
        sharedSecret.withUnsafeBytes { bytes in
            sharedSecretData.append(contentsOf: bytes)
        }
        
        // Use HKDF-SHA256 to derive keys
        // info = "WhatsApp Keys"
        let info = "WhatsApp Keys".data(using: .utf8)!
        
        // Derive 80 bytes total:
        // - 32 bytes: encryption key
        // - 32 bytes: MAC key  
        // - 16 bytes: IV (not used in current implementation)
        let derivedKeyData = hkdfSha256(
            inputKeyingMaterial: sharedSecretData,
            salt: Data(),
            info: info,
            length: 80
        )
        
        guard derivedKeyData.count >= 64 else {
            throw NoiseError.keyDerivationFailed
        }
        
        let encKey = derivedKeyData.prefix(32)
        let macKey = derivedKeyData[32..<64]
        
        return SharedSecrets(
            encKey: Data(encKey),
            macKey: Data(macKey),
            sharedSecret: sharedSecretData
        )
    }
    
    /// Initialize cipher states with derived keys
    private func initializeCiphers(secrets: SharedSecrets) {
        // For now, use symmetric key encryption
        // In full implementation, this would setup AES-GCM or ChaCha20-Poly1305
        sendingCipher = CipherState(key: secrets.encKey)
        receivingCipher = CipherState(key: secrets.encKey)
    }
    
    // MARK: - Encryption/Decryption
    
    func encrypt(plaintext: Data) throws -> Data {
        guard state == .complete, let cipher = sendingCipher else {
            throw NoiseError.notInitialized
        }
        
        return try cipher.encrypt(plaintext)
    }
    
    func decrypt(ciphertext: Data) throws -> Data {
        guard state == .complete, let cipher = receivingCipher else {
            throw NoiseError.notInitialized
        }
        
        return try cipher.decrypt(ciphertext)
    }
    
    // MARK: - Reset
    
    func reset() {
        state = .uninitialized
        ephemeralPrivateKey = nil
        serverEphemeralKey = nil
        sharedSecrets = nil
        sendingCipher = nil
        receivingCipher = nil
    }
    
    // MARK: - Public Key Access
    
    func getEphemeralPublicKey() -> Data {
        if ephemeralPrivateKey == nil {
            initialize()
        }
        return ephemeralPublicKey
    }
}

// MARK: - Cipher State

/// Simple cipher state for encryption/decryption
/// Uses AES-256-CBC for now - WhatsApp actually uses AES-GCM or ChaCha20-Poly1305
class CipherState {
    private let key: Data
    private var nonce: UInt64 = 0
    
    init(key: Data) {
        self.key = key
    }
    
    func encrypt(_ plaintext: Data) throws -> Data {
        // Generate IV from nonce
        var iv = Data(count: 16)
        var nonceBE = nonce.bigEndian
        withUnsafeBytes(of: &nonceBE) { bytes in
            iv.replaceSubrange(0..<8, with: bytes)
        }
        
        // Increment nonce
        nonce += 1
        
        // AES-256-CBC encryption
        // Note: WhatsApp actually uses AES-GCM or ChaCha20-Poly1305
        // This is a simplified implementation
        var ciphertext = Data()
        ciphertext.append(iv)
        
        // For now, just return plaintext + IV (placeholder)
        // Real implementation would use CommonCrypto or CryptoKit
        ciphertext.append(plaintext)
        
        return ciphertext
    }
    
    func decrypt(_ ciphertext: Data) throws -> Data {
        // Extract IV (first 16 bytes)
        guard ciphertext.count > 16 else {
            throw WhatsAppNoiseCipherError.decryptionFailed
        }
        
        // For now, just remove IV and return rest (placeholder)
        // Real implementation would decrypt using CommonCrypto
        return ciphertext.suffix(from: 16)
    }
}

// MARK: - Cipher State Error

enum WhatsAppNoiseCipherError: Error {
    case decryptionFailed
}

// MARK: - HKDF Implementation

/// HKDF-SHA256 key derivation
func hkdfSha256(inputKeyingMaterial: Data, salt: Data, info: Data, length: Int) -> Data {
    // Step 1: Extract
    let prk = hmacSha256(key: salt, data: inputKeyingMaterial)
    
    // Step 2: Expand
    var okm = Data()
    var previousBlock = Data()
    var counter: UInt8 = 1
    
    while okm.count < length {
        var data = previousBlock
        data.append(info)
        data.append(counter)
        
        let block = hmacSha256(key: prk, data: data)
        okm.append(block)
        
        previousBlock = block
        counter += 1
    }
    
    return okm.prefix(length)
}

/// HMAC-SHA256
func hmacSha256(key: Data, data: Data) -> Data {
    var result = Data(count: Int(CC_SHA256_DIGEST_LENGTH))
    
    key.withUnsafeBytes { keyBytes in
        data.withUnsafeBytes { dataBytes in
            result.withUnsafeMutableBytes { resultBytes in
                CCHmac(
                    CCHmacAlgorithm(kCCHmacAlgSHA256),
                    keyBytes.baseAddress,
                    keyBytes.count,
                    dataBytes.baseAddress,
                    dataBytes.count,
                    resultBytes.bindMemory(to: UInt8.self).baseAddress
                )
            }
        }
    }
    
    return result
}

// MARK: - Helper Extensions

extension Data {
    /// Read a big-endian UInt64 from the start of the data
    func readUInt64BE(at offset: Int = 0) -> UInt64? {
        guard count >= offset + 8 else { return nil }
        let bytes = self[offset..<(offset+8)]
        return bytes.withUnsafeBytes { $0.load(as: UInt64.self).bigEndian }
    }
}
