import Foundation
import XCTest

final class ReleaseArtifactsTests: XCTestCase {
    private let repositoryRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    private func contents(of relativePath: String) throws -> String {
        try String(contentsOf: repositoryRoot.appendingPathComponent(relativePath), encoding: .utf8)
    }

    func testReleasePublishesNoZipSoThatVersion120SendsUsersToTheReleasePage() throws {
        for path in [".github/workflows/release.yml", "Scripts/make_release.sh"] {
            let script = try contents(of: path)
            XCTAssertFalse(script.contains(".zip"), "\(path) still produces a zip")
            XCTAssertTrue(script.contains("Maccopy-$VERSION.tar.gz"), "\(path) does not produce the tar.gz")
        }
    }

    func testHomebrewCaskPointsToTheReleaseArchive() throws {
        let checksum = String(repeating: "a", count: 64)
        let outputDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("cask-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: outputDirectory) }
        let caskFile = outputDirectory.appendingPathComponent("maccopy.rb")

        let script = Process()
        script.executableURL = URL(fileURLWithPath: "/bin/bash")
        script.arguments = [
            repositoryRoot.appendingPathComponent("Scripts/update_homebrew_cask.sh").path,
            "2.0.0",
            checksum,
            caskFile.path,
        ]
        script.standardOutput = FileHandle.nullDevice
        try script.run()
        script.waitUntilExit()

        XCTAssertEqual(script.terminationStatus, 0)
        let cask = try String(contentsOf: caskFile, encoding: .utf8)
        XCTAssertTrue(cask.contains("version \"2.0.0\""))
        XCTAssertTrue(cask.contains("sha256 \"\(checksum)\""))
        XCTAssertTrue(cask.contains("releases/download/v#{version}/Maccopy-#{version}.tar.gz\""))
        XCTAssertTrue(cask.contains("depends_on macos: :sonoma"))
    }
}
