import CryptoKit
import Foundation

public enum UpdateSignatureResult: Equatable, Sendable {
    case valid
    case invalidSignature
    case malformedPublicKey
    case malformedSignature
}

public enum UpdateSignature {
    private static let signatureLength = 64

    public static func verify(signatureBase64: String, publicKeyBase64: String, data: Data) -> UpdateSignatureResult {
        guard let keyData = Data(base64Encoded: publicKeyBase64.trimmingCharacters(in: .whitespacesAndNewlines)),
              let publicKey = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData)
        else { return .malformedPublicKey }
        guard let signature = Data(base64Encoded: signatureBase64.trimmingCharacters(in: .whitespacesAndNewlines)),
              signature.count == signatureLength
        else { return .malformedSignature }
        return publicKey.isValidSignature(signature, for: data) ? .valid : .invalidSignature
    }
}
