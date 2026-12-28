import Foundation
import PulseModel
import Testing

@testable import PulseAnalysis

struct SizeQueryTests {
    private func snapshot(_ bundleID: String, at time: Double) -> SizeSnapshot {
        SizeSnapshot(
            recordedAt: Date(timeIntervalSince1970: time), bundleID: bundleID, version: "1",
            buildNumber: "1", source: .manual, configuration: nil, label: nil, buildID: nil,
            components: [])
    }

    @Test func filtersByAppThenTakesTheNewest() {
        let old = snapshot("com.example.demo", at: 1)
        let other = snapshot("com.example.other", at: 4)
        let middle = snapshot("com.example.demo", at: 2)
        let new = snapshot("com.example.demo", at: 3)

        let result = SizeQuery(bundleID: "COM.example.Demo", limit: 2)
            .apply(to: [old, other, new, middle])

        #expect(result == [new, middle])
    }
}
