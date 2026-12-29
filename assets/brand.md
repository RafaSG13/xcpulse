# xcpulse brand

Source of truth for the visual identity of xcpulse. Regenerate assets from here; do not hand-edit them.

## Identity

| | |
| --- | --- |
| Name | xcpulse |
| Slug | `xcpulse` |
| Tagline | What Xcode doesn't tell you: builds, app size, simulators. |
| GitHub description | Terminal companion for Xcode on macOS: keeps the build history that Xcode discards and tells you when a scheme gets slower. App size and simulator shortcuts are next. Local only, no network. |
| Topics | build-times, cli, derived-data, developer-tools, ios, launchd, macos, swift, terminal, xcode |
| Homepage | none |

## Palette

| Role | Hex | Tailwind |
| --- | --- | --- |
| Wordmark start | `#047857` | emerald-700 |
| Wordmark mid | `#10b981` | emerald-500 |
| Wordmark end | `#a3e635` | lime-400 |
| Icon light | `#6ee7b7` | emerald-300 |
| Icon dark | `#047857` | emerald-700 |
| Accent | `#a3e635` | lime-400 |
| Badge | `#10b981` | emerald-500 |

## Icon

An X, the first letter of the name and of Xcode, with one stroke drawn as a heartbeat trace: the pulse of your builds.

Elements: solid diagonal (emerald gradient) cut where the trace crosses it, pulse diagonal (emerald to lime), soft lime glow.

File: `assets/xcpulse-icon.svg` (viewBox `0 0 120 120`).

## Typography

- Wordmark: ANSI Shadow (figlet), uppercase, 6 rows, `ui-monospace` stack, 16 px bold, gradient fill.
- Diagrams and social preview: system sans (`-apple-system, BlinkMacSystemFont, "Segoe UI", Helvetica, Arial, sans-serif`).
- Code and commands: `ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, "Liberation Mono", monospace`.

## Files

| Path | What it is |
| --- | --- |
| `assets/xcpulse-logo.svg` | Header logo (icon + wordmark, generated) |
| `assets/xcpulse-icon.svg`, `assets/xcpulse-icon.png` | Square icon (hand-drawn source) and its 512 px PNG |
| `assets/workflow.svg` | README diagram, hand-maintained, light and dark through `prefers-color-scheme` |
| `assets/terminal.png` | 584x330 card with `builds compare` and `builds stats`, used by the social preview. Real output over invented projects; the colors are added |
| `assets/social-preview.png` | 1280x640 social preview (upload by hand) |
| `assets/menu-bar-light.png`, `assets/menu-bar-dark.png` | The menu bar panel at 2x with invented data, rendered from `PanelView` |

## Regenerate

`<skills>` is the folder that holds the `repo-brand` skill. Run from the repository root.

```sh
B=<skills>/repo-brand/scripts/brandkit.py
python3 $B logo --name xcpulse --icon assets/xcpulse-icon.svg --colors '#047857,#10b981,#a3e635' --prefix xcpulse --out assets/xcpulse-logo.svg
python3 $B render assets/xcpulse-icon.svg --size 512x512 --out assets/xcpulse-icon.png
python3 $B social --name xcpulse --icon assets/xcpulse-icon.svg --colors '#047857,#10b981,#a3e635' --prefix xcpulse \
  --headline "What Xcode doesn't tell you" \
  --line 'Build history that outlives DerivedData' --line 'Tells you when a scheme gets slower' --line 'On your Mac, no network' \
  --hero assets/terminal.png --out assets/social-preview.png
```

## Rules

- Do not recolor outside this palette.
- Never use output from real work projects in public images.
- Never stretch the logo; keep its aspect ratio (`width="100%"` with the fixed `height` in the SVG).
- The icon must stay readable at 32 px.
- Every image in the README has alt text that describes its content.
- Repository content is English.
