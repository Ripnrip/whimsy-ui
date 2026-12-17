import Foundation
import Testing
@testable import MotionKitCore

@Suite("Golden trace")
struct MotionGoldenTraceTests {
    @Test func fixtureMatchesTheCore() throws {
        let got = MotionKitTrace.golden()
        if ProcessInfo.processInfo.environment["WRITE_GOLDEN"] == "1" {
            try FileManager.default.createDirectory(
                at: fixtureURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try got.write(to: fixtureURL, atomically: true, encoding: .utf8)
        }
        let expected = try String(contentsOf: fixtureURL, encoding: .utf8)
        #expect(got == expected)
        #expect(got.contains("scramble"))
        #expect(got.contains("roll decimal 99 100"))
    }

    private var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/golden-trace.txt")
    }
}
