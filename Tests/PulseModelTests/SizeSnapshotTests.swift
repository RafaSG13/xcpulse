import Foundation
import Testing

@testable import PulseModel

@Suite("SizeSnapshot")
struct SizeSnapshotTests {
    private let snapshot = SizeSnapshot(
        recordedAt: Date(timeIntervalSinceReferenceDate: 100.5),
        bundleID: "com.example.demo",
        version: "1.2.0",
        buildNumber: "42",
        source: .manual,
        configuration: nil,
        label: "release",
        buildID: nil,
        components: [
            SizeComponent(name: "Demo", kind: .executable, bytes: 10),
            SizeComponent(name: "A.framework", kind: .framework, bytes: 20),
            SizeComponent(name: "Assets.car", kind: .assetCatalog, bytes: 30),
        ]
    )

    @Test("totalBytes suma los componentes")
    func totalBytes() {
        #expect(snapshot.totalBytes == 60)
    }

    @Test("ida y vuelta JSON con configuration nil")
    func jsonRoundTrip() throws {
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(SizeSnapshot.self, from: data)
        #expect(decoded == snapshot)
    }
}
