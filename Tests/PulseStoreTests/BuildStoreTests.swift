import Foundation
import PulseModel
import Testing

@testable import PulseStore

@Suite("BuildStore")
struct BuildStoreTests {
    private func tempDir() -> URL {
        FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    }

    private func record(_ id: String, startedAt: Double = 1_700_000_000.125) -> BuildRecord {
        BuildRecord(
            id: id, project: "Demo", derivedDataFolder: "Demo-abc", scheme: "Demo",
            action: .build, startedAt: Date(timeIntervalSince1970: startedAt),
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

    @Test("sync: primera vez añade todo")
    func syncFirstTime() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = BuildStore(directory: dir)
        let result = try store.sync(scanned: [record("a"), record("b"), record("c")])
        #expect(result.added.count == 3)
        #expect(result.total == 3)
    }

    @Test("sync: repetir no añade nada")
    func syncRepeated() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = BuildStore(directory: dir)
        let scanned = [record("a"), record("b"), record("c")]
        _ = try store.sync(scanned: scanned)
        let result = try store.sync(scanned: scanned)
        #expect(result.added.isEmpty)
        #expect(result.total == 3)
        #expect(try store.load().count == 3)
    }

    @Test("sync: uno nuevo anterior se devuelve solo y ordenado")
    func syncOneNew() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = BuildStore(directory: dir)
        let scanned = [record("a"), record("b"), record("c")]
        _ = try store.sync(scanned: scanned)
        let older = record("d", startedAt: 1_600_000_000)
        let result = try store.sync(scanned: scanned + [older])
        #expect(result.added == [older])
        #expect(result.total == 4)
    }

    @Test("sync: duplicados dentro del scan se cuentan una vez")
    func syncDuplicateInScan() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = BuildStore(directory: dir)
        let result = try store.sync(scanned: [record("a"), record("a")])
        #expect(result.added.count == 1)
        #expect(result.total == 1)
    }

    @Test("sync concurrente no duplica líneas")
    func syncConcurrent() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = BuildStore(directory: dir)
        let scanned = (0..<50).map { record("build-\($0)") }
        DispatchQueue.concurrentPerform(iterations: 8) { _ in
            do {
                _ = try store.sync(scanned: scanned)
            } catch {
                Issue.record(error)
            }
        }
        #expect(try store.load().count == 50)
    }

    @Test("withExclusiveLock devuelve el valor de body")
    func lockReturnsValue() throws {
        let dir = tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(try StoreLock.withExclusiveLock(in: dir) { 42 } == 42)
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
