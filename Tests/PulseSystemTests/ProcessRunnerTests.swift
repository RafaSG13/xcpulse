import PulseSystem
import Testing

// Serialized: runAttached changes the SIGINT disposition of the whole process.
@Suite(.serialized) struct ProcessRunnerTests {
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

    @Test func attachedForwardsInterruptToTheChild() throws {
        // The child interrupts us, as Ctrl-C would, until the signal comes back to it.
        let script = """
            trap 'exit 7' INT
            for _ in $(seq 100); do kill -INT $PPID; sleep 0.1; done
            """

        #expect(try runner.runAttached("/bin/sh", ["-c", script]) == 7)
    }
}
