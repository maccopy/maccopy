import XCTest
import MaccopyCore

final class LinkFetchPolicyTests: XCTestCase {
    private func rejection(_ urlString: String) -> LinkFetchRejection? {
        LinkFetchPolicy.evaluate(urlString: urlString)
    }

    func testAllowsPlainHTTPSPages() {
        XCTAssertNil(rejection("https://example.com"))
        XCTAssertNil(rejection("https://www.example.com/docs/page.html"))
        XCTAssertNil(rejection("https://example.com:443/a"))
        XCTAssertNil(rejection("https://example.com/a#section-2"))
        XCTAssertNil(rejection("https://example.com./a"))
    }

    func testRejectsNonHTTPSSchemes() {
        XCTAssertEqual(rejection("http://example.com"), .insecureScheme)
        XCTAssertEqual(rejection("ftp://example.com"), .insecureScheme)
        XCTAssertEqual(rejection("file:///etc/passwd"), .insecureScheme)
        XCTAssertEqual(rejection("example.com"), .insecureScheme)
    }

    func testRejectsCredentials() {
        XCTAssertEqual(rejection("https://user:pass@example.com"), .credentials)
        XCTAssertEqual(rejection("https://user@example.com"), .credentials)
        XCTAssertEqual(rejection("https://example.com@127.0.0.1/"), .credentials)
    }

    func testRejectsBackslashTricks() {
        XCTAssertEqual(rejection(#"https://127.1.1.1:80\@127.2.2.2:80/"#), .invalidURL)
    }

    func testRejectsQueryStrings() {
        XCTAssertEqual(rejection("https://example.com/login?token=abc"), .queryString)
        XCTAssertEqual(rejection("https://example.com/?"), .queryString)
    }

    func testRejectsSensitiveFragments() {
        XCTAssertEqual(rejection("https://example.com/cb#access_token=abc"), .sensitiveFragment)
        XCTAssertEqual(rejection("https://example.com/#token"), .sensitiveFragment)
        XCTAssertEqual(rejection("https://example.com/#a%3Db"), .sensitiveFragment)
        XCTAssertTrue(LinkFetchPolicy.isSensitiveFragment("SESSION"))
        XCTAssertFalse(LinkFetchPolicy.isSensitiveFragment("installation"))
    }

    func testRejectsNonDefaultPorts() {
        XCTAssertEqual(rejection("https://example.com:8443/"), .nonDefaultPort)
        XCTAssertEqual(rejection("https://example.com:22/"), .nonDefaultPort)
    }

    func testRejectsIPLiteralsInEveryEncoding() {
        for host in [
            "127.0.0.1", "8.8.8.8", "127.1", "2130706433", "0x7f.0.0.1", "0177.0.0.1",
            "[::1]", "[::ffff:127.0.0.1]", "[0:0:0:0:0:ffff:127.0.0.1]", "[2001:4860:4860::8888]",
        ] {
            XCTAssertEqual(rejection("https://\(host)/"), .ipLiteral, host)
        }
    }

    func testRejectsPrivateHostNames() {
        for host in [
            "localhost", "LOCALHOST", "localhost.", "app.localhost", "printer.local", "db.internal",
            "nas.home.arpa", "router.lan", "wiki.intranet", "router",
        ] {
            XCTAssertEqual(rejection("https://\(host)/"), .privateHost, host)
        }
    }

    func testRejectsInternationalizedHostsFailClosed() {
        XCTAssertEqual(rejection("https://xn--bcher-kva.example/a"), .invalidHost)
        XCTAssertEqual(rejection("https://bücher.example/a"), .invalidHost)
    }

    func testRejectsMalformedHosts() {
        XCTAssertEqual(LinkFetchPolicy.evaluateHost("127%2e0%2e0%2e1"), .invalidHost)
        XCTAssertEqual(LinkFetchPolicy.evaluateHost("-bad.example.com"), .invalidHost)
        XCTAssertEqual(LinkFetchPolicy.evaluateHost("a..example.com"), .invalidHost)
        XCTAssertEqual(LinkFetchPolicy.evaluateHost("under_score.example.com"), .invalidHost)
        XCTAssertEqual(LinkFetchPolicy.evaluateHost("example.c0m"), .invalidHost)
    }

    func testPublicIPv4Addresses() {
        XCTAssertTrue(LinkFetchPolicy.isPublicAddress("93.184.216.34"))
        XCTAssertTrue(LinkFetchPolicy.isPublicAddress("8.8.8.8"))
        XCTAssertTrue(LinkFetchPolicy.isPublicAddress("172.32.0.1"))
        XCTAssertTrue(LinkFetchPolicy.isPublicAddress("100.128.0.1"))
    }

    func testPrivateAndReservedIPv4Addresses() {
        for address in [
            "0.0.0.0", "10.1.2.3", "100.64.0.1", "127.0.0.1", "127.255.255.254", "169.254.169.254",
            "172.16.0.1", "172.31.255.255", "192.168.1.1", "192.0.0.1", "192.0.2.1", "198.18.0.1",
            "198.51.100.1", "203.0.113.1", "224.0.0.1", "255.255.255.255",
        ] {
            XCTAssertFalse(LinkFetchPolicy.isPublicAddress(address), address)
        }
    }

    func testPrivateAndReservedIPv6Addresses() {
        for address in [
            "::", "::1", "fc00::1", "fd12:3456::1", "fe80::1", "fe80::1%en0", "ff02::1",
            "::ffff:127.0.0.1", "::ffff:10.0.0.1", "::127.0.0.1", "64:ff9b::a00:1", "2001:db8::1",
            "2002:7f00:1::",
        ] {
            XCTAssertFalse(LinkFetchPolicy.isPublicAddress(address), address)
        }
    }

    func testPublicIPv6Addresses() {
        XCTAssertTrue(LinkFetchPolicy.isPublicAddress("2001:4860:4860::8888"))
        XCTAssertTrue(LinkFetchPolicy.isPublicAddress("::ffff:8.8.8.8"))
        XCTAssertTrue(LinkFetchPolicy.isPublicAddress("64:ff9b::808:808"))
    }

    func testGarbageIsNotPublic() {
        XCTAssertFalse(LinkFetchPolicy.isPublicAddress(""))
        XCTAssertFalse(LinkFetchPolicy.isPublicAddress("example.com"))
        XCTAssertFalse(LinkFetchPolicy.isPublicAddress("2130706433"))
    }

    func testAllAddressesMustBePublic() {
        XCTAssertTrue(LinkFetchPolicy.areAllPublic(["8.8.8.8", "2001:4860:4860::8888"]))
        XCTAssertFalse(LinkFetchPolicy.areAllPublic(["8.8.8.8", "127.0.0.1"]))
        XCTAssertFalse(LinkFetchPolicy.areAllPublic([]))
    }

    func testLimitsAreTight() {
        XCTAssertEqual(LinkFetchPolicy.maxPageBytes, 256 * 1024)
        XCTAssertLessThanOrEqual(LinkFetchPolicy.maxFaviconBytes, LinkFetchPolicy.maxPageBytes)
        XCTAssertLessThanOrEqual(LinkFetchPolicy.requestTimeout, 5)
        XCTAssertLessThanOrEqual(LinkFetchPolicy.maxRedirects, 5)
    }
}
