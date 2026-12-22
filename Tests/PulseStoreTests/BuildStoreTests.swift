import Foundation
import PulseModel
import Testing

@testable import PulseStore

@Suite("BuildStore")
struct BuildStoreTests {
    private func tempDir() -> URL {
        FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    }

    private func record(_ id: String) -> BuildRecord {
        BuildRecord(
            id: id, project: "Demo", derivedDataFolder: "Demo-abc", scheme: "Demo",
            action: .build, startedAt: Date(timeIntervalSince1970: 1_700_000_000.125),
            endedAt: Date(timeIntervalSince1970: 1_700_000_012.5), status: .succeeded,
            errors: 0, warnings: 2)
    }

    @Test("round-trip conserva milisegundos")
    func roundTrip() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = BuildStore(directory: dir)
        try store.append([record("a"), record("b")])
        #expect(try store.load() == [record("a"), record("b")])
    }

    @Test("load sin fichero devuelve vacío y append([]) no crea nada")
    func empty() throws {
        let dir = tempDir()
        let store = BuildStore(directory: dir)
        #expect(try store.load().isEmpty)
        try store.append([])
        #expect(!FileManager.default.fileExists(atPath: dir.path(percentEncoded: false)))
    }

    @Test("appends sucesivos no se pisan y son una línea por registro")
    func appendTwice() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = BuildStore(directory: dir)
        try store.append([record("a")])
        try store.append([record("b")])
        let lines = try String(contentsOf: store.fileURL, encoding: .utf8)
            .split(separator: "\n")
        #expect(lines.count == 2)
        #expect(try store.load().map(\.id) == ["a", "b"])
    }

    @Test("línea corrupta lanza corruptLine con su número")
    func corrupt() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = BuildStore(directory: dir)
        try store.append([record("a")])
        let handle = try FileHandle(forWritingTo: store.fileURL)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data("{nope\n".utf8))
        try handle.close()
        #expect {
            try store.load()
        } throws: { error in
            guard case StoreError.corruptLine(_, let line, _) = error else { return false }
            return line == 2
        }
    }
}
