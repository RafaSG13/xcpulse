# Repository Guidelines

## Project overview
xcpulse is a Swift CLI (and later a menu bar app) that reads Xcode build logs from DerivedData, stores build history locally, measures app size over time, and wraps common `simctl` shortcuts. Work is tracked as GitHub Projects cards (milestones M0–M8 in `ROADMAP.md`). No network access.

## Status
No code yet. Everything is created card by card, starting with M0-01. Do not assume any target or API exists until its card is done.

## Targets and dependency rules
Targets are created in the card listed below, never earlier (SwiftPM fails on targets without sources).

| Target | Type | Depends on | Responsibility | Card |
|---|---|---|---|---|
| `xcpulse` | executable | all + ArgumentParser | Subcommands, flags, stdout and stderr | M0-01 |
| `PulseModel` | library | nothing | `BuildRecord`, `SizeSnapshot`, enums. Foundation only | M1-01 |
| `PulseXcode` | library | PulseModel, PulseSystem (from M5-03) | Read DerivedData, manifests and .app bundles | M1-02 |
| `PulseFormat` | library | PulseModel | Pure formatting: durations, bytes, tables | M1-04 |
| `PulseStore` | library | PulseModel | JSONL, `PulseHome`, `PulseConfig`, lock | M2-01 |
| `PulseAnalysis` | library | PulseModel | Pure statistics and diffs, no I/O | M2-03 |
| `PulseSystem` | library | nothing | `ProcessRunner` and `LaunchAgent` | M4-01 |
| `PulseSim` | library | PulseSystem | `SimCommand` and `Simulator` | M6-01 |
| `XcpulseBar` | executable | PulseModel, PulseXcode, PulseStore, PulseAnalysis, PulseFormat, PulseSim | Menu bar app | M7-01 |

Rule: `xcpulse`/`XcpulseBar` → `Pulse*`; `PulseAnalysis` and `PulseFormat` have no I/O; no library imports ArgumentParser, SwiftUI or AppKit.

## Commands
```sh
make build    # swift build
make test     # swift test
make lint     # swift format lint --strict --recursive
make fmt      # swift format --in-place --recursive
make check    # lint + build (+ test from M1-01)
make install  # release build copied to ~/.local/bin
```
Until M1-01, `check` = lint + build.

## Conventions
- Swift 6 language mode.
- Swift Testing (`import Testing`, `@Test`, `#expect`), never XCTest.
- Errors are per-module enums conforming to `Error, Equatable, CustomStringConvertible`, with lowercase English messages.
- JSON uses camelCase keys; dates are ISO 8601 with fractional seconds.
- No mutable global state.
- Inject `Date`, `Calendar`, `TimeZone`, `FileManager`, `CommandRunning` and paths into functions with logic.
- `///` doc comments on every `public` symbol.

## Testing
Fixtures live in `Tests/<Target>Tests/Fixtures`. The equivalent of Go's `t.TempDir` is `FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)`, removed with `defer`.

## Learning workflow
Rafael implements cards; assistants review and guide, never implement unrequested.
