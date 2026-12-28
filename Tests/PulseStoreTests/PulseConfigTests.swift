import Foundation
import PulseStore
import Testing

@Suite("PulseConfig")
struct PulseConfigTests {
    private func load(json: String?) throws -> PulseConfig {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        if let json {
            try Data(json.utf8).write(to: directory.appending(path: "config.json"))
        }
        return try PulseConfig.load(from: directory)
    }

    @Test("sin archivo o con {} es la configuración vacía", arguments: [nil, "{}"])
    func empty(json: String?) throws {
        #expect(try load(json: json) == PulseConfig())
    }

    @Test("lee las claves presentes y completa las que faltan")
    func partial() throws {
        let config = try load(json: #"{"bundleID":"com.a","links":{"home":"demo://home"}}"#)
        #expect(config == PulseConfig(bundleID: "com.a", links: ["home": "demo://home"]))
    }

    @Test("un JSON roto dice qué archivo es", arguments: ["{", #"{"links": 3}"#])
    func malformed(json: String) throws {
        let error = #expect(throws: ConfigError.self) { try load(json: json) }
        guard case .invalidFile(let path, _) = error else {
            Issue.record("expected invalidFile, got \(String(describing: error))")
            return
        }
        #expect(path.hasSuffix("/config.json"))
    }

    @Test("una URL pasa tal cual y un alias se resuelve")
    func links() throws {
        let config = PulseConfig(links: ["home": "demo://home"])
        #expect(try config.resolveLink("demo://x") == "demo://x")
        #expect(try config.resolveLink("home") == "demo://home")
    }

    @Test("un alias desconocido lista los conocidos en orden")
    func unknownNames() {
        let config = PulseConfig(links: ["b": "x://b", "a": "x://a"])

        let link = #expect(throws: ConfigError.self) { try config.resolveLink("nope") }
        let push = #expect(throws: ConfigError.self) { try config.resolvePush("nope") }

        #expect(link?.description == "unknown link 'nope' (known: a, b)")
        #expect(push?.description == "unknown push 'nope' (no pushes in config)")
    }

    @Test("los pushes expanden ~, por ruta y por alias", arguments: ["~/p.json", "order"])
    func pushes(arg: String) throws {
        let path = try PulseConfig(pushes: ["order": "~/p.json"]).resolvePush(arg)
        #expect(path.hasPrefix("/"))
        #expect(path.hasSuffix("/p.json"))
    }

    @Test("el bundle ID explícito gana al de la configuración")
    func bundleID() throws {
        let config = PulseConfig(bundleID: "com.a")
        #expect(try config.bundleID(explicit: nil) == "com.a")
        #expect(try config.bundleID(explicit: "com.b") == "com.b")
        #expect(throws: ConfigError.missingBundleID) {
            try PulseConfig().bundleID(explicit: nil)
        }
    }
}
