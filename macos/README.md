# Ritmo for macOS

Native version of Ritmo (SwiftUI and AppKit). It reads and writes the same data folder as the web version, described in [../docs/data-format.md](../docs/data-format.md), so both versions share your subjects, progress and hours.

## What it does

- **Menu bar timer** with seconds and a working menu (Start focus, Pause, Resume, Stop and log, Skip break, Show Ritmo).
- **Notifications** with the system sound at the end of each focus and break.
- **Today:** the timer ring (click to start or pause, right-click for more, Space), subject and lesson pickers, today's goal, edital progress, total time and today's study cycle.
- **Edital:** lesson states, topics (not started, in progress, done) read from each PDF's bookmarks or contents page or typed in, attaching PDFs, adding PDFs as lessons, adding, renaming and removing subjects and lessons.
- **History:** period, subject and unit filters, a daily chart against the goal, time per subject, all-time total, streak, and sessions with time added by hand.
- **Settings:** daily goal, timer lengths, study cycle, switching concurso, importing a course folder, test notification, data folder.

First-time setup (creating the data folder and the first concurso) still happens in the web version.

## Building

Needs Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen), which makes the Xcode project from `project.yml`:

```bash
brew install xcodegen
cd macos
xcodegen
open Ritmo.xcodeproj
```

In Xcode choose the **Ritmo** scheme and **My Mac**, then Product › Run (Cmd+R). It signs to run locally, so no Apple developer account is needed.

`Ritmo.xcodeproj` is generated: change `project.yml` and run `xcodegen` again rather than editing the project in Xcode.

## Using it next to the web version

Run one version at a time. Both write `timer.json` and `sessions.json`, and the web version keeps its own copy of your sessions in memory, so time logged by one can be overwritten by the other while both are open.
