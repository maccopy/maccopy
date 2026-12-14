import Foundation
import MaccopyCore

let arguments = CommandLine.arguments
guard arguments.count == 4 else {
    FileHandle.standardError.write(Data("usage: VerifyUpdateSignature <public-key-base64> <signature-base64> <file>\n".utf8))
    exit(64)
}

let fileURL = URL(fileURLWithPath: arguments[3])
guard let data = try? Data(contentsOf: fileURL, options: .mappedIfSafe) else {
    FileHandle.standardError.write(Data("cannot read \(fileURL.path)\n".utf8))
    exit(66)
}

let result = UpdateSignature.verify(signatureBase64: arguments[2], publicKeyBase64: arguments[1], data: data)
guard result == .valid else {
    FileHandle.standardError.write(Data("signature check failed: \(result)\n".utf8))
    exit(1)
}
print("signature valid for \(fileURL.lastPathComponent)")
