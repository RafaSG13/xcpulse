import PulseSystem
import Testing

@Suite struct ProcessRunnerTests {
    let runner = ProcessRunner()

    @Test func capturesStdout() throws {
        let result = try runner.run("/bin/echo", ["hi"])

        #expect(result.status == 0)
        #expect(result.stdout == "hi\n")
        #expect(result.stderr.isEmpty)
    }

    @Test func capturesStderrAndStatus() throws {
        let result = try runner.run("/bin/sh", ["-c", "echo err >&2; exit 3"])

        #expect(result.status == 3)
        #expect(result.stdout.isEmpty)
        #expect(result.stderr == "err\n")
    }

    @Test func largeOutputDoesNotDeadlock() throws {
        let result = try runner.run("/bin/sh", ["-c", "yes x | head -c 200000"])

        #expect(result.status == 0)
        #expect(result.stdout.utf8.count == 200_000)
    }

    @Test func attachedReturnsStatus() throws {
        #expect(try runner.runAttached("/bin/sh", ["-c", "exit 4"]) == 4)
    }
}
