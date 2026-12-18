# Ritmo for macOS

Native version of Ritmo (SwiftUI and AppKit). It reads and writes the same data folder as the web version, described in [../docs/data-format.md](../docs/data-format.md), so both versions share your subjects, progress and hours.

## What it does

- **Menu bar timer** with seconds and a working menu (Start focus, Pause, Resume, Stop and log, Skip break, Show Ritmo).
- **Notifications** with the system sound at the end of each focus and break.
- **Today:** the timer ring (click to start or pause, right-click for more, Space), subject and lesson pickers, today's goal, edital progress, total time, today's study cycle, and a GitHub-style grid of study days coloured by how much of each day's goal was met.
- **Edital:** lesson states, topics (not started, in progress, done) read from each PDF's bookmarks or contents page or typed in, attaching PDFs, adding PDFs as lessons, adding, renaming and removing subjects and lessons.
- **History:** period, subject and unit filters, a daily chart against the goal, time per subject, all-time total, streak, and sessions with time added by hand.
- **Settings:** daily goal, timer lengths, study cycle, switching concurso, importing a course folder, test notification, language, data folder.
- **English and Brazilian Portuguese.** Settings › Language picks System (follows the Mac), English or Português; Restart Ritmo applies it. Your subjects, lessons and topics are shown as you wrote them.
- **First-time setup:** when the data folder has no Ritmo data, a setup screen asks for the data folder (or an existing one to open), the daily goal and the first concurso, with an optional course folder to import.

## Building and installing

Needs Xcode (selected with `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`) and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`). Then:

```bash
cd macos
./install.sh
```

The script makes the Xcode project from `project.yml`, builds a release copy, quits Ritmo if it's running, puts the new copy in `/Applications`, removes the build folder and opens Ritmo again. It signs to run locally, so no Apple developer account is needed.

## Releases (DMG)

`./make-dmg.sh` builds a universal copy (Apple silicon and Intel) and packs it into `dist/Ritmo-<version>.dmg`, with an Applications shortcut to drag it into.

On GitHub, the **Release** workflow does the same on a Mac runner whenever a version tag is pushed, and publishes the DMG as a GitHub release:

```bash
git tag -a v0.3.0 -m "Ritmo 0.3.0"
git push origin main --tags
```

Bump `MARKETING_VERSION` in `project.yml` and add a section to `CHANGELOG.md` first; the release notes come from that section. Codeberg gets the tag but no DMG, because Codeberg has no Mac runners.

The app is signed to run locally, not notarized by Apple (that needs a paid Apple Developer account). macOS therefore blocks it the first time after a download: open it once, then System Settings › Privacy & Security › **Open Anyway**.

## Translations

Interface text goes through `L("English text")` (in `Helpers.swift`); the English text is the key. The Portuguese is in `Ritmo/pt-BR.lproj/Localizable.strings`, one `"English" = "Português";` line per key, with the same placeholders (`%@` for text, `%ld` for numbers). A new string in the code needs a line there, or it shows in English.

To work on the code in Xcode instead: `xcodegen && open Ritmo.xcodeproj`, then Product › Run (Cmd+R). `Ritmo.xcodeproj` and `Ritmo/Info.plist` are generated: change `project.yml` and run `xcodegen` again rather than editing them in Xcode.

## Using it next to the web version

Run one version at a time. Both write `timer.json` and `sessions.json`, and the web version keeps its own copy of your sessions in memory, so time logged by one can be overwritten by the other while both are open.
