import XCTest
import MaccopyCore

final class UpdateSignatureTests: XCTestCase {
    private let rfc8032PublicKey = "d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a"
    private let rfc8032EmptyMessageSignature =
        "e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b"

    private func base64(fromHex hex: String) -> String {
        var bytes = [UInt8]()
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2)
            bytes.append(UInt8(hex[index..<next], radix: 16)!)
            index = next
        }
        return Data(bytes).base64EncodedString()
    }

    func testAcceptsValidSignature() {
        let result = UpdateSignature.verify(
            signatureBase64: base64(fromHex: rfc8032EmptyMessageSignature),
            publicKeyBase64: base64(fromHex: rfc8032PublicKey),
            data: Data()
        )
        XCTAssertEqual(result, .valid)
    }

    func testRejectsTamperedData() {
        let result = UpdateSignature.verify(
            signatureBase64: base64(fromHex: rfc8032EmptyMessageSignature),
            publicKeyBase64: base64(fromHex: rfc8032PublicKey),
            data: Data([0x00])
        )
        XCTAssertEqual(result, .invalidSignature)
    }

    func testRejectsSignatureFromAnotherKey() {
        let otherKey = Data(repeating: 0x11, count: 32).base64EncodedString()
        let result = UpdateSignature.verify(
            signatureBase64: base64(fromHex: rfc8032EmptyMessageSignature),
            publicKeyBase64: otherKey,
            data: Data()
        )
        XCTAssertNotEqual(result, .valid)
    }

    func testRejectsMalformedPublicKey() {
        let result = UpdateSignature.verify(
            signatureBase64: base64(fromHex: rfc8032EmptyMessageSignature),
            publicKeyBase64: "not-a-key",
            data: Data()
        )
        XCTAssertEqual(result, .malformedPublicKey)
    }

    func testRejectsMalformedSignature() {
        let result = UpdateSignature.verify(
            signatureBase64: "@@@",
            publicKeyBase64: base64(fromHex: rfc8032PublicKey),
            data: Data()
        )
        XCTAssertEqual(result, .malformedSignature)
    }

    func testRejectsTruncatedSignature() {
        let truncated = Data(repeating: 1, count: 32).base64EncodedString()
        let result = UpdateSignature.verify(
            signatureBase64: truncated,
            publicKeyBase64: base64(fromHex: rfc8032PublicKey),
            data: Data()
        )
        XCTAssertEqual(result, .malformedSignature)
    }
}
