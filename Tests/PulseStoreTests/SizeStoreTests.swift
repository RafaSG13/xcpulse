import Foundation
import PulseModel
import Testing

@testable import PulseStore

@Suite("SizeStore")
struct SizeStoreTests {
    private func tempDir() -> URL {
        FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    }

    private func snapshot(label: String?) -> SizeSnapshot {
        SizeSnapshot(
            recordedAt: Date(timeIntervalSince1970: 1_700_000_000.125),
            bundleID: "com.example.demo", version: "1.2.0", buildNumber: "42", source: .manual,
            configuration: nil, label: label, buildID: nil,
            components: [SizeComponent(name: "Demo", kind: .executable, bytes: 6000)])
    }

    @Test("el fichero genérico devuelve lo que se añade")
    func genericRoundTrip() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = JSONLinesFile<SizeSnapshot>(url: dir.appending(path: "nested/any.jsonl"))
        let snapshots = [snapshot(label: "a"), snapshot(label: nil)]

        try file.append(snapshots)

        #expect(try file.load() == snapshots)
    }

    @Test("sin fichero devuelve vacío y append([]) no crea nada")
    func empty() throws {
        let dir = tempDir()
        let store = SizeStore(directory: dir)

        #expect(try store.load().isEmpty)
        try store.append([])
        #expect(!FileManager.default.fileExists(atPath: dir.path(percentEncoded: false)))
    }

    @Test("appends sucesivos se acumulan en sizes.jsonl")
    func appendTwice() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = SizeStore(directory: dir)
        let snapshots = [snapshot(label: "a"), snapshot(label: "b")]

        try store.append([snapshots[0]])
        try store.append([snapshots[1]])

        #expect(store.fileURL.lastPathComponent == "sizes.jsonl")
        #expect(try store.load() == snapshots)
    }
}
