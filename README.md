# xcpulse

Your Xcode day in numbers: build history, app size over time, and simulator shortcuts.

## Status

Early bootstrap. Built card by card; see the [board](https://github.com/users/RafaSG13/projects/8).

## Planned commands

```
xcpulse builds scan [--derived-data PATH]
xcpulse builds sync [--derived-data PATH]
xcpulse builds list [--project P] [--scheme S] [--limit 20]
xcpulse builds today
xcpulse builds stats [--days 7]
xcpulse builds compare [--days 7] [--threshold 10]
xcpulse agent install | uninstall | status
xcpulse size record PATH [--label TEXT]          # .app, .ipa or .xcarchive
xcpulse size list [--app BUNDLE_ID] [--limit 20]
xcpulse size diff [--app BUNDLE_ID] [--source manual|build] [--top 15] [BASE] [HEAD]
xcpulse sim open URL|FAVORITE [--device D]
xcpulse sim push PAYLOAD|FAVORITE [--bundle-id B] [--device D]
xcpulse sim perm grant|revoke|reset SERVICE [--bundle-id B] [--device D]
xcpulse sim statusbar clean|reset [--device D]
xcpulse sim appearance light|dark|toggle [--device D]
xcpulse sim container [--bundle-id B] [--device D]
xcpulse sim screenshot [--output PATH] [--device D]
xcpulse sim record [--output PATH] [--device D]
xcpulse sim location LAT LON [--device D]
xcpulse sim links
xcpulse config path
```

`--device` defaults to `booted`.

## How it works

Xcode keeps only one or two build logs per project. xcpulse reads each project's `LogStoreManifest.plist` in `~/Library/Developer/Xcode/DerivedData`, appends every new build to a JSONL history in `~/Library/Application Support/xcpulse/` (override with `XCPULSE_HOME`), and computes statistics from that history. It uses no network.

## Architecture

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

## Contributing

xcpulse is also a learning project, built in small milestones and concrete cards:

1. Take an issue from the **Todo** column of the [board](https://github.com/users/RafaSG13/projects/8) and move it to **In Progress** (WIP limit: at most 2 at a time; GitHub Projects does not enforce it, so it is kept by hand).
2. Read its *Aprende* and *Hecho cuando* sections.
3. Implement it yourself.
4. Ask for review; once *Hecho cuando* holds, close it (**Done** column).

## License

MIT © 2026 Rafael Serrano Gamarra. See [LICENSE](LICENSE).
