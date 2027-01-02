<p align="center">
  <img src="assets/xcpulse-logo.svg" alt="xcpulse: a green X with one stroke drawn as a heartbeat trace, next to the name in ASCII art" width="100%">
</p>

<p align="center"><b>What Xcode doesn't tell you: builds, app size, simulators.</b></p>

<p align="center">
  <a href="#installation">Installation</a> · <a href="#quick-start">Quick start</a> · <a href="#usage">Usage</a> · <a href="#menu-bar">Menu bar</a> · <a href="#roadmap">Roadmap</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/swift-6.4-F05138?style=for-the-badge&logo=swift&logoColor=white" alt="Swift 6.4">
  <img src="https://img.shields.io/badge/macOS-15%2B-047857?style=for-the-badge&logo=apple&logoColor=white" alt="macOS 15 or later">
  <img src="https://img.shields.io/badge/data-local%20only-10b981?style=for-the-badge" alt="Data local only">
  <img src="https://img.shields.io/badge/status-in%20development-65a30d?style=for-the-badge" alt="Status in development">
  <img src="https://img.shields.io/badge/license-MIT-2ea44f?style=for-the-badge" alt="License MIT">
</p>

**A local companion for Xcode, not a build system or a cloud service.** It keeps your build history, tells you when a scheme gets slower, records how much your app weighs and which parts grew, and shortens the simulator commands you type every day. Use it from the terminal or from the [menu bar](#menu-bar).

```sh
git clone https://github.com/RafaSG13/xcpulse.git && cd xcpulse
make install          # the xcpulse command
make install-bar      # the menu bar app
```

## Highlights

- **History that outlives DerivedData.** Xcode keeps only one or two build logs per project. xcpulse records every build it finds once, in a file it never trims.
- **Regressions, not impressions.** `builds compare` sets the median of the last days against the days before and calls each scheme a regression, an improvement or noise. With fewer than 5 builds on either side it says `insufficient data`. The first build of a scheme after a clean is left out, so full builds are not compared with incremental ones.
- **The cost of waiting.** `builds today` and `builds stats` add up the time spent on builds, with median, p90 and longest.
- **Records on its own.** `agent install` loads a launchd agent that syncs every 10 minutes. A file lock keeps it from colliding with a sync you run by hand.
- **Size without effort.** `builds sync` also measures the iOS apps each new successful build wrote, so `size diff --source build` shows the trend.
- **Simulator without the syntax.** `sim open home` opens a deep link by name, `sim statusbar clean` gets a device ready for screenshots and `sim record` captures a bug until you press Ctrl-C.
- **At a glance.** The menu bar shows today's waiting time; its panel adds the week, slower schemes, size changes and simulator buttons.
- **Local by design.** No network access. The history is a JSONL file you can read, grep and delete.

<p align="center">
  <img src="assets/workflow.svg" alt="How xcpulse works: Xcode writes a LogStoreManifest.plist per project in DerivedData. xcpulse builds sync reads those manifests, run by hand or every 10 minutes by the launchd agent, and appends each new build once to builds.jsonl. The commands builds list, today, stats and compare read that history." width="100%">
</p>

---

## Installation

```sh
git clone https://github.com/RafaSG13/xcpulse.git
cd xcpulse
make install          # release build, copied to ~/.local/bin/xcpulse
```

| Requirement | Version |
| --- | --- |
| macOS | 15 or later |
| Swift toolchain | 6.4 or later |

`~/.local/bin` has to be on your `PATH`. Use `make install PREFIX=/other/path` to install under `/other/path/bin`.

To uninstall, run `xcpulse agent uninstall` if you installed the agent, then `make uninstall` with the same `PREFIX`. Your history stays.

## Quick start

```sh
xcpulse builds sync       # record the builds Xcode has in DerivedData
xcpulse agent install     # keep recording them every 10 minutes
```

The outputs below use sample data.

```text
$ xcpulse builds today
Today: 9 builds, 7m 58s waiting (median 27s, p90 1m 41s, longest 1m 41s)
```

```text
$ xcpulse builds compare
PROJECT  SCHEME         BASE         HEAD         DELTA   VERDICT
Nimbus   Nimbus         1m 15s (32)  1m 43s (31)  +37.4%  regression
Atlas    AtlasKit       31s (6)      25s (8)      -19.1%  improvement
Nimbus   NimbusWidgets  18s (8)      18s (10)     -3.0%   noise
```

`BASE` and `HEAD` are the median build time of the previous 7 days and the last 7 days, with the number of builds in parentheses.

## Usage

| Command | What it does |
| --- | --- |
| `xcpulse builds scan [--derived-data PATH]` | List the builds found in DerivedData, without recording them |
| `xcpulse builds sync [--derived-data PATH]` | Record the builds that are not in the history yet |
| `xcpulse builds list [-p PROJECT] [-s SCHEME] [--limit 20]` | List recorded builds, newest first |
| `xcpulse builds today` | Show how long you waited for Xcode today |
| `xcpulse builds stats [--days 7]` | Show build time statistics per day |
| `xcpulse builds compare [--days 7] [--threshold 10]` | Compare the last days against the days before |
| `xcpulse agent install` | Record builds automatically every 10 minutes |
| `xcpulse agent status` | Show whether the agent is loaded and when it last ran |
| `xcpulse agent uninstall` | Stop recording builds automatically |
| `xcpulse size record PATH [--label TEXT]` | Measure an `.app`, `.ipa` or `.xcarchive` and record it |
| `xcpulse size list [--app BUNDLE_ID] [--limit 20]` | List recorded sizes, newest first |
| `xcpulse size diff [--app BUNDLE_ID] [--source manual\|build] [--top 15] [BASE HEAD]` | Show which parts of an app grew or shrank |
| `xcpulse sim open URL\|LINK` | Open a URL, or a link from `config.json` |
| `xcpulse sim links` | List the links in `config.json` |
| `xcpulse sim push PAYLOAD\|PUSH [--bundle-id B]` | Send a push from a `.json` file, or one from `config.json` |
| `xcpulse sim perm grant\|revoke\|reset SERVICE [--bundle-id B]` | Change an app permission; `reset` without `--bundle-id` affects every app |
| `xcpulse sim statusbar clean\|reset` | Show 9:41 with full signal and battery, or restore the status bar |
| `xcpulse sim appearance light\|dark\|toggle` | Switch between light and dark |
| `xcpulse sim container [--bundle-id B]` | Open an app's data container in Finder |
| `xcpulse sim screenshot [--output PATH]` | Save a PNG, on the Desktop by default |
| `xcpulse sim record [--output PATH]` | Record a video until Ctrl-C, on the Desktop by default |
| `xcpulse sim location LAT LON` | Simulate a location; put `--` before a negative coordinate |
| `xcpulse config path` | Print the path of `config.json` |

Every `sim` command except `links` accepts `--device NAME|UDID`; the default is `booted`.

The history lives in `~/Library/Application Support/xcpulse/`. Set `XCPULSE_HOME` to keep it somewhere else.

### Favorites

`config.json` lives next to the history and is edited by hand. Every key is optional.

```json
{
  "bundleID": "com.example.demo",
  "links": { "home": "demo://home", "cart": "demo://cart" },
  "pushes": { "order": "~/push/order-shipped.json" }
}
```

With it, `xcpulse sim open home` opens `demo://home`, and `sim push`, `sim perm` and `sim container` use `com.example.demo` unless you pass `--bundle-id`.

## Menu bar

```sh
make install-bar      # build XcpulseBar.app, copy it to ~/Applications and open it
```

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/menu-bar-dark.png">
    <img src="assets/menu-bar-light.png" alt="The xcpulse menu bar panel with sample data: 7 minutes 58 seconds waiting on Xcode today, a bar chart of the last seven days, a warning that the Nimbus scheme is 37% slower, an app that grew 1.2 MB, the last five builds with their status and duration, and buttons for the booted simulator." width="340">
  </picture>
</p>

The menu bar item shows how long you waited for Xcode today. Its hammer turns into a warning triangle while some scheme is slower. Click it to see:

- Today's total, number of builds and median, over a chart of the last 7 days.
- The schemes that got slower and how much the last built app grew or shrank. With no slower scheme it says `No build regressions`, or how many builds the last built one still needs to be compared.
- The last 5 builds, with status, start time and duration.
- Buttons for the booted simulator: screenshot, clean or restore the status bar, and light or dark. The links of `config.json` are under `Open deep link`.

The selector at the top shows one project instead of `All projects`: the total, the chart, the warnings, the builds and the menu bar number follow it, and the app remembers the choice. Sizes of a project are those recorded after its builds.

It records new builds and app sizes a few seconds after Xcode finishes a build, every 60 seconds as a fallback, or with the sync button (⌘R), and works alongside the agent. Turn on `Open at login` to keep it there. To remove it, turn that off, quit (⌘Q) and delete `~/Applications/XcpulseBar.app`. The app is signed ad hoc and is not notarized.

## Roadmap

Work is split into [milestones](https://github.com/RafaSG13/xcpulse/milestones), in this order.

| Area | What it brings | Milestones | Status |
| --- | --- | --- | --- |
| Build history | Read, record and compare Xcode builds; background agent | M0-M4 | Done |
| App size | Measure an `.app`, `.ipa` or `.xcarchive` and see what grew | M5 | Done |
| Simulator | Deep links, push, permissions, status bar, screenshots, recordings | M6 | Done |
| Menu bar | Today's build time, regressions and simulator actions; release v0.1.0 | M7-M8 | Done |
| Disk | See and recover the space Xcode takes | M9 | Planned |
| Build context | Compare build times by branch and by Xcode version | M10 | Planned |
| More simulator | Clean reinstall, app logs and crash reports | M11 | Planned |
| Size details | Largest and duplicated files inside an app | M12 | Planned |
| Notifications | Slow builds and new regressions | M13 | Planned |
| Compile hotspots | Which targets and files make a build slow | M14 | Planned |
| Test history | Slow and flaky tests over time | M15 | Planned |
| Simulator data | UserDefaults, Dynamic Type and contrast | M16 | Planned |
| Signing | Provisioning profiles about to expire | M17 | Planned |
| Menu bar freshness | Instant refresh, custom DerivedData, clean builds compared apart | M18 | Planned |
| Builds in the panel | Project filter, build actions, weekly comparison and trends | M19 | Planned |
| Simulator in the panel | Device picker, recording, favorite pushes and a screenshot shortcut | M20 | Planned |
| Preferences | Settings window, time and size budgets | M21 | Planned |

## Architecture

A thin executable over small libraries. The analysis and formatting ones do no I/O.

| Target | Depends on | Responsibility |
| --- | --- | --- |
| `xcpulse` | all of the below, ArgumentParser | Subcommands, flags, stdout and stderr |
| `PulseModel` | nothing | `BuildRecord`, `SizeSnapshot` and their enums |
| `PulseXcode` | PulseModel, PulseSystem | Read DerivedData, its manifests and app bundles |
| `PulseStore` | PulseModel | JSONL build and size histories, their location and lock, and `config.json` |
| `PulseAnalysis` | PulseModel | Statistics and comparisons |
| `PulseFormat` | PulseModel | Durations, percentages and tables |
| `PulseSystem` | nothing | Run processes and describe the launchd agent |
| `PulseSim` | PulseSystem | Describe `simctl` commands and run them |
| `XcpulseBar` | the libraries above except PulseSystem | Menu bar app |

## Development

```sh
make build    # swift build
make test     # swift test
make lint     # swift format lint --strict
make fmt      # format in place
make check    # lint, build and test
```

xcpulse is also a learning project, built in small cards. To take one:

1. Pick an [open issue](https://github.com/RafaSG13/xcpulse/issues). Milestones that touch something new start with a spike.
2. Read *Objetivo* and *Hecho cuando* (the cards are in Spanish).
3. Implement it yourself; the folded help is there for when you get stuck.
4. Open a pull request once *Hecho cuando* holds.

## Built with

- [swift-argument-parser](https://github.com/apple/swift-argument-parser): subcommands, flags and `--help`.

## License

[MIT](LICENSE)
