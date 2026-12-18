# Ritmo

**English** · [Português](README.pt-BR.md)

A study tracker and Pomodoro timer for concursos, Brazil's public service exams, as a native Mac app.

Ritmo turns your course folder into an edital checklist and times your study against a daily goal. It shows how much of the edital you've covered, what the study cycle says to study today, and how many hours you've put in.

## Features

- **Edital progress.** Import a course folder with one subfolder per subject and numbered PDFs inside. Each PDF becomes a lesson, and Ritmo reads its topics from the PDF's bookmarks or contents page. Mark lessons and topics as you go, overall and per subject.
- **Pomodoro timer.** Focus intervals of 40 minutes with 5-minute breaks and a 15-minute long break by default, tagged with the subject and lesson. Only focus time counts toward your hours.
- **Menu bar timer.** The time left, with seconds, and a menu to start, pause, resume, stop and log, or skip a break.
- **Notifications** with the system sound at the end of each focus and break.
- **Daily goal** in hours and minutes. Each day keeps the goal it had, so raising it later doesn't change the past.
- **Study cycle.** A seven-day cycle (D1–D7) that shows what to study today and the next unfinished lesson of each subject.
- **Study days grid.** A GitHub-style grid on the Today screen, each day coloured by how much of that day's goal you met.
- **History.** Time per day against the goal, time per subject, all-time total, streak, and every session. You can add time by hand for study away from the computer.
- **Several concursos.** Subjects belong to you, not to one exam, so progress in a subject carries over to the next concurso that uses it.
- **English and Brazilian Portuguese**, chosen in Settings.

## Install

1. Download the latest `Ritmo-<version>.dmg` from [Releases](https://github.com/eloymelo/ritmo/releases/latest).
2. Open the DMG and drag Ritmo into Applications.
3. Open Ritmo. macOS blocks it the first time, because the app isn't notarized by Apple (that needs a paid developer account). Go to System Settings › Privacy & Security and click **Open Anyway**. You only do this once.
4. Allow notifications when Ritmo asks.

Requires macOS 14 or later, on Apple silicon or Intel.

## First run

> **Known limit:** the Mac app can't create a new data folder yet. It opens an existing one. First-time setup (the data folder, the daily goal and the first concurso) is still done in the [web version](#web-version), which only runs inside the Claude desktop app. Setting up from the Mac app itself is planned.

With a data folder in place, import your course in Settings › **Import a course folder…**, then use **Find topics in the PDFs** in the Edital tab.

## Course folder layout

```
My course/
  Portugues/
    1. Ortografia Oficial.pdf
    2. Emprego das classes de palavras.pdf
  Conhecimentos Bancarios/
    1. Estrutura do Sistema Financeiro Nacional.pdf
    ...
```

The number before the title sets the lesson order. Folder names without accents get them back for common words (Portugues → Português, Matematica → Matemática), and every name can be edited during import. PDFs stay where they are; Ritmo links to them.

## Your data

Everything stays on your computer as plain JSON files in a folder you choose, by default `iCloud Drive › Ritmo`. There's no account, server or tracking. The files are documented in [docs/data-format.md](docs/data-format.md), so you can back them up, read them or move them.

## Build from source

You need Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`):

```bash
git clone https://github.com/eloymelo/ritmo.git
cd ritmo/macos
./install.sh
```

The script builds a release copy and installs it in `/Applications`. Details on building, releases and translations are in [macos/README.md](macos/README.md).

## Web version

`web/` holds the first version, a single-page pilot that runs as an app installed from the Claude desktop app. It reads and writes the same data folder. It's kept for the first-time setup and is no longer developed.

## Repository

| Path | What it is |
|---|---|
| `macos/` | The Mac app (SwiftUI and AppKit) |
| `web/` | The web pilot |
| `docs/data-format.md` | The data folder's files |
| `CHANGELOG.md` | Changes per version |

The code is on [GitHub](https://github.com/eloymelo/ritmo), with a mirror on [Codeberg](https://codeberg.org/eloymelo/ritmo). Releases with the DMG are on GitHub.

## License

[MIT](LICENSE).
