import XCTest
import MaccopyCore

final class ImageStorageTests: XCTestCase {
    private let sampleHash = String(repeating: "ab", count: 32)

    func testContentHashIsStableSHA256Hex() {
        let first = ImageStorage.contentHash(of: Data("abc".utf8))
        XCTAssertEqual(first, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        XCTAssertEqual(first, ImageStorage.contentHash(of: Data("abc".utf8)))
        XCTAssertNotEqual(first, ImageStorage.contentHash(of: Data("abd".utf8)))
        XCTAssertTrue(ImageStorage.isValidContentHash(first))
    }

    func testRejectsMalformedHashes() {
        XCTAssertFalse(ImageStorage.isValidContentHash(""))
        XCTAssertFalse(ImageStorage.isValidContentHash(String(repeating: "A", count: 64)))
        XCTAssertFalse(ImageStorage.isValidContentHash("../" + String(repeating: "a", count: 61)))
        XCTAssertNil(ImageStorage.thumbnailFileName(forHash: "../../etc/passwd"))
        XCTAssertNil(ImageStorage.originalFileName(forHash: "x", type: ImageFormat.png))
    }

    func testFileNamesAreContentAddressed() {
        XCTAssertEqual(ImageStorage.thumbnailFileName(forHash: sampleHash), "\(sampleHash)-thumb.png")
        XCTAssertEqual(ImageStorage.originalFileName(forHash: sampleHash, type: ImageFormat.jpeg), "\(sampleHash).jpg")
        XCTAssertEqual(ImageStorage.originalFileName(forHash: sampleHash, type: ImageFormat.heic), "\(sampleHash).heic")
        XCTAssertNil(ImageStorage.originalFileName(forHash: sampleHash, type: "com.adobe.pdf"))
    }

    func testPreferredTypeFollowsQualityOrder() {
        XCTAssertEqual(ImageFormat.preferredType(among: [ImageFormat.tiff, ImageFormat.png]), ImageFormat.png)
        XCTAssertEqual(ImageFormat.preferredType(among: ["public.utf8-plain-text", ImageFormat.tiff]), ImageFormat.tiff)
        XCTAssertEqual(ImageFormat.preferredType(among: [ImageFormat.gif, ImageFormat.jpeg]), ImageFormat.jpeg)
        XCTAssertNil(ImageFormat.preferredType(among: ["public.utf8-plain-text"]))
    }

    func testOriginalSizeLimit() {
        XCTAssertTrue(ImageStorage.shouldStoreOriginal(byteCount: 1))
        XCTAssertTrue(ImageStorage.shouldStoreOriginal(byteCount: ImageStorage.maxOriginalBytes))
        XCTAssertFalse(ImageStorage.shouldStoreOriginal(byteCount: ImageStorage.maxOriginalBytes + 1))
        XCTAssertFalse(ImageStorage.shouldStoreOriginal(byteCount: 0))
    }

    func testSaveOutcomeKeepsEntryUnlessBothWritesFail() {
        XCTAssertEqual(ImageSaveOutcome.from(originalSaved: true, thumbnailSaved: true), .complete)
        XCTAssertEqual(ImageSaveOutcome.from(originalSaved: false, thumbnailSaved: true), .thumbnailOnly)
        XCTAssertEqual(ImageSaveOutcome.from(originalSaved: true, thumbnailSaved: false), .originalOnly)
        XCTAssertEqual(ImageSaveOutcome.from(originalSaved: false, thumbnailSaved: false), .failed)
        XCTAssertTrue(ImageSaveOutcome.thumbnailOnly.keepsEntry)
        XCTAssertTrue(ImageSaveOutcome.originalOnly.keepsEntry)
        XCTAssertFalse(ImageSaveOutcome.failed.keepsEntry)
    }

    func testOrphansAreFilesNotReferencedByAnyEntry() {
        let image = ClipboardEntry.makeImage(
            thumbnailFileName: "\(sampleHash)-thumb.png", originalFileName: "\(sampleHash).png",
            originalType: ImageFormat.png, contentHash: sampleHash)
        let legacy = ClipboardEntry.makeImage(fileName: "legacy.png")
        let text = ClipboardEntry.makeText("legacy-orphan.png")
        let orphans = ImageStorage.orphanedFileNames(
            existing: ["\(sampleHash)-thumb.png", "\(sampleHash).png", "legacy.png", "old.png", "legacy-orphan.png", ".DS_Store"],
            entries: [image, legacy, text]
        )
        XCTAssertEqual(orphans, ["legacy-orphan.png", "old.png"])
    }

    func testSharedFileStaysWhileAnyEntryReferencesIt() {
        var pinnedCopy = ClipboardEntry.makeImage(
            thumbnailFileName: "\(sampleHash)-thumb.png", originalFileName: "\(sampleHash).png",
            originalType: ImageFormat.png, contentHash: sampleHash)
        pinnedCopy.isPinned = true
        XCTAssertEqual(
            ImageStorage.orphanedFileNames(existing: ["\(sampleHash)-thumb.png", "\(sampleHash).png"], entries: [pinnedCopy]),
            []
        )
        XCTAssertEqual(
            ImageStorage.orphanedFileNames(existing: ["\(sampleHash)-thumb.png", "\(sampleHash).png"], entries: []),
            ["\(sampleHash)-thumb.png", "\(sampleHash).png"]
        )
    }

    func testUnreferencedFilesOfRemovedEntriesSkipSharedAndUnsafeNames() {
        let shared = ClipboardEntry.makeImage(
            thumbnailFileName: "\(sampleHash)-thumb.png", originalFileName: "\(sampleHash).png",
            originalType: ImageFormat.png, contentHash: sampleHash)
        let removedCopy = ClipboardEntry.makeImage(
            thumbnailFileName: "\(sampleHash)-thumb.png", originalFileName: "\(sampleHash).png",
            originalType: ImageFormat.png, contentHash: sampleHash)
        let removedOnly = ClipboardEntry.makeImage(fileName: "gone.png")
        let hostile = ClipboardEntry.makeImage(fileName: "../history.json")
        XCTAssertEqual(
            ImageStorage.unreferencedFileNames(of: [removedCopy, removedOnly, hostile], remaining: [shared]),
            ["gone.png"]
        )
    }

    func testRemoveOrphanedFilesDeletesOnlyUnreferencedFiles() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let keep = "\(String(repeating: "1", count: 64))-thumb.png"
        let orphan = "\(String(repeating: "2", count: 64))-thumb.png"
        for name in [keep, orphan, ".hidden", "user-file.png"] {
            try SecureFileStore.writeAtomically(Data(name.utf8), to: directory.appendingPathComponent(name))
        }
        let removed = try ImageStorage.removeOrphanedFiles(
            in: directory, keeping: [ClipboardEntry.makeImage(fileName: keep)])
        XCTAssertEqual(removed, [orphan])
        XCTAssertEqual(
            try FileManager.default.contentsOfDirectory(atPath: directory.path).sorted(),
            [".hidden", keep, "user-file.png"].sorted()
        )
    }

    func testLegacyEntryDecodesWithoutNewFields() throws {
        let legacy = ClipboardEntry.makeImage(fileName: "a.png")
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(legacy)) as! [String: Any]
        json.removeValue(forKey: "originalImageFileName")
        json.removeValue(forKey: "imageContentHash")
        let decoded = try JSONDecoder().decode(
            ClipboardEntry.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(decoded.imageFileNames, ["a.png"])
        XCTAssertNil(decoded.imageContentHash)
    }

    func testNewFieldsRoundTrip() throws {
        let entry = ClipboardEntry.makeImage(
            thumbnailFileName: nil, originalFileName: "\(sampleHash).png",
            originalType: ImageFormat.png, contentHash: sampleHash)
        let decoded = try JSONDecoder().decode(ClipboardEntry.self, from: JSONEncoder().encode(entry))
        XCTAssertEqual(decoded, entry)
        XCTAssertEqual(decoded.imageFileNames, ["\(sampleHash).png"])
    }
}
