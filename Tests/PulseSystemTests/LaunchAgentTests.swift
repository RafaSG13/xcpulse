import Foundation
import PulseSystem
import Testing

@Suite struct LaunchAgentTests {
    private func decode(_ agent: LaunchAgent) throws -> [String: Any] {
        let object = try PropertyListSerialization.propertyList(
            from: agent.plistData(), format: nil)
        return try #require(object as? [String: Any])
    }

    @Test func plistWithoutEnvironment() throws {
        let plist = try decode(LaunchAgent(executablePath: "/u/bin/xcpulse", logPath: "/tmp/l"))

        #expect(plist["Label"] as? String == LaunchAgent.label)
        #expect(plist["ProgramArguments"] as? [String] == ["/u/bin/xcpulse", "builds", "sync"])
        #expect(plist["StartInterval"] as? Int == 600)
        #expect(plist["RunAtLoad"] as? Bool == true)
        #expect(plist["StandardOutPath"] as? String == "/tmp/l")
        #expect(plist["StandardErrorPath"] as? String == "/tmp/l")
        #expect(plist["EnvironmentVariables"] == nil)
    }

    @Test func plistWithEnvironment() throws {
        let agent = LaunchAgent(
            executablePath: "/u/bin/xcpulse",
            logPath: "/tmp/l",
            environment: ["XCPULSE_HOME": "/tmp/h"]
        )

        let environment = try decode(agent)["EnvironmentVariables"] as? [String: String]

        #expect(environment?["XCPULSE_HOME"] == "/tmp/h")
    }
}
