import PulseSim
import PulseSystem
import Synchronization
import Testing

/// Records every call and answers with the scripted results, in order.
private final class FakeRunner: CommandRunning {
    struct Call: Equatable {
        var executable: String
        var arguments: [String]
    }

    private struct State {
        var calls: [Call] = []
        var results: [ProcessResult]
    }

    private let state: Mutex<State>

    init(_ results: ProcessResult...) {
        state = Mutex(State(results: results))
    }

    var calls: [Call] { state.withLock { $0.calls } }

    func run(_ executable: String, _ arguments: [String]) throws -> ProcessResult {
        state.withLock {
            $0.calls.append(Call(executable: executable, arguments: arguments))
            return $0.results.removeFirst()
        }
    }

    func runAttached(_ executable: String, _ arguments: [String]) throws -> Int32 {
        try run(executable, arguments).status
    }
}

@Suite struct SimulatorTests {
    @Test func runsThroughXcrunAndReturnsStdout() throws {
        let runner = FakeRunner(ProcessResult(status: 0, stdout: "out", stderr: ""))

        let output = try Simulator(runner: runner).run(.openURL("x://y"))

        #expect(output == "out")
        #expect(
            runner.calls == [
                .init(
                    executable: "/usr/bin/xcrun",
                    arguments: ["simctl", "openurl", "booted", "x://y"])
            ])
    }

    @Test func usesTheGivenDevice() throws {
        let runner = FakeRunner(ProcessResult(status: 0, stdout: "", stderr: ""))

        try Simulator(device: "ABC", runner: runner).run(.statusBarReset)

        #expect(runner.calls.first?.arguments == ["simctl", "status_bar", "ABC", "clear"])
    }

    @Test func failureCarriesTrimmedStderr() {
        let runner = FakeRunner(
            ProcessResult(status: 1, stdout: "", stderr: "No devices are booted.\n"))

        let error = #expect(throws: SimError.self) {
            try Simulator(runner: runner).run(.statusBarClean)
        }

        #expect(error?.description == "simctl failed (1): No devices are booted.")
    }

    @Test(arguments: [("dark\n", Appearance.light), ("light\n", .dark)])
    func toggleSetsTheOpposite(current: String, expected: Appearance) throws {
        let runner = FakeRunner(
            ProcessResult(status: 0, stdout: current, stderr: ""),
            ProcessResult(status: 0, stdout: "", stderr: ""))

        #expect(try Simulator(runner: runner).toggleAppearance() == expected)
        #expect(
            runner.calls.last?.arguments
                == ["simctl", "ui", "booted", "appearance", expected.rawValue])
    }

    @Test func toggleRejectsRuntimesWithoutAppearance() {
        let runner = FakeRunner(ProcessResult(status: 0, stdout: "unsupported\n", stderr: ""))

        #expect(throws: SimError.appearanceUnavailable("unsupported")) {
            try Simulator(runner: runner).toggleAppearance()
        }
        #expect(runner.calls.count == 1)
    }
}
