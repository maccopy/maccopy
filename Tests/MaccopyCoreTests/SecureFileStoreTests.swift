import XCTest
import MaccopyCore

final class SecureFileStoreTests: XCTestCase {
    private var root: URL!

    override func setUpWithError() throws {
        root = try makeTemporaryDirectory()
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
    }

    func testAtomicWriteCreatesPrivateFileAndDirectory() throws {
        let file = root.appendingPathComponent("Maccopy/history.json")
        try SecureFileStore.writeAtomically(payload("[]"), to: file)
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "[]")
        XCTAssertEqual(SecureFileStore.permissions(of: file), 0o600)
        XCTAssertEqual(SecureFileStore.permissions(of: file.deletingLastPathComponent()), 0o700)
    }

    func testAtomicWriteTightensExistingLooseFile() throws {
        let file = root.appendingPathComponent("history.json")
        FileManager.default.createFile(atPath: file.path, contents: payload("old"), attributes: [.posixPermissions: 0o644])
        try SecureFileStore.writeAtomically(payload("new"), to: file)
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "new")
        XCTAssertEqual(SecureFileStore.permissions(of: file), 0o600)
    }

    func testRestrictExistingTreeAppliesModesRecursively() throws {
        let images = root.appendingPathComponent("images", isDirectory: true)
        try FileManager.default.createDirectory(at: images, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o755])
        let image = images.appendingPathComponent("a.png")
        let history = root.appendingPathComponent("history.json")
        FileManager.default.createFile(atPath: image.path, contents: payload("png"), attributes: [.posixPermissions: 0o644])
        FileManager.default.createFile(atPath: history.path, contents: payload("[]"), attributes: [.posixPermissions: 0o666])
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: root.path)

        try SecureFileStore.restrictExistingTree(at: root)

        XCTAssertEqual(SecureFileStore.permissions(of: root), 0o700)
        XCTAssertEqual(SecureFileStore.permissions(of: images), 0o700)
        XCTAssertEqual(SecureFileStore.permissions(of: image), 0o600)
        XCTAssertEqual(SecureFileStore.permissions(of: history), 0o600)
    }

    func testRestrictExistingTreeDoesNotFollowSymlinks() throws {
        let outside = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: outside) }
        let target = outside.appendingPathComponent("elsewhere.txt")
        FileManager.default.createFile(atPath: target.path, contents: payload("x"), attributes: [.posixPermissions: 0o644])
        try FileManager.default.createSymbolicLink(at: root.appendingPathComponent("link"), withDestinationURL: target)

        try SecureFileStore.restrictExistingTree(at: root)

        XCTAssertEqual(SecureFileStore.permissions(of: target), 0o644)
    }

    func testRestrictMissingTreeIsNoOp() throws {
        XCTAssertNoThrow(try SecureFileStore.restrictExistingTree(at: root.appendingPathComponent("missing")))
    }
}
