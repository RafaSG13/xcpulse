import Testing

@testable import PulseStore

@Suite("PulseHome")
struct PulseHomeTests {
    @Test("XCPULSE_HOME tiene prioridad, incluso con espacios")
    func override() {
        let url = PulseHome.directory(environment: ["XCPULSE_HOME": "/tmp/my home"])
        #expect(url.path(percentEncoded: false) == "/tmp/my home/")
    }

    @Test("vacío o ausente usa Application Support", arguments: [[:], ["XCPULSE_HOME": ""]])
    func fallback(env: [String: String]) {
        let path = PulseHome.directory(environment: env).path(percentEncoded: false)
        #expect(path.hasSuffix("/Library/Application Support/xcpulse/"))
    }
}
