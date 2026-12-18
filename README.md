# Ritmo

A study tracker and Pomodoro timer for concursos (Brazilian public service exams).

Ritmo turns your course folder into an edital checklist and times your study against a daily goal:

- **Edital progress:** import a folder with one subfolder per subject and numbered PDFs inside. Each PDF becomes a lesson; Ritmo reads the topics from each PDF's table of contents. Mark lessons and topics as you go and see how much of the edital you've covered, overall and per subject.
- **Timer:** Pomodoro intervals (40/5/15 by default) tagged with the subject and lesson you're studying. Only focus time counts. Menu bar timer and notifications.
- **Daily goal:** set in hours and minutes; each day keeps the goal it had, so raising it later doesn't change the past.
- **Study cycle:** a seven-day cycle (D1–D7) that shows what to study today and the next unfinished lesson of each subject.
- **History:** time per day against the goal, time per subject, all-time total, streak, and every session, with time added by hand when you studied away from the computer.
- **Several concursos:** subjects belong to you, not to one exam, so progress in a subject carries over when you start another concurso that uses it.

All data stays on your computer as plain JSON files in a folder you choose (iCloud Drive by default). The format is documented in [docs/data-format.md](docs/data-format.md).

## Versions

| Folder | What | Status |
|---|---|---|
| `web/` | Single-file web app, installed as a desktop app from the Claude desktop app | v0.1.0, in use |
| `macos/` | Native macOS app (SwiftUI) reading the same data folder | v0.3.0: timer, Today, Edital, History and Settings, in English or Portuguese; DMG in Releases; see [macos/README.md](macos/README.md) |

## Running the web version

`web/index.html` is a self-contained page that uses the Claude desktop app's `desktop` capability for file access, notifications and the menu bar item. It runs as an artifact installed from the Claude desktop app ("Install as app"); opened in an ordinary browser it only shows an install notice.

On first start it asks for file access, then for:

1. the data folder (default `~/Library/Mobile Documents/com~apple~CloudDocs/Ritmo`);
2. the course folder to import;
3. the daily goal and today's cycle day.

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

The number before the title sets the lesson order. Folder names without accents get them back for common words (Portugues → Português, Matematica → Matemática), and every name can be edited during import.

## Known limits (web version)

- The menu bar item can't show seconds while running and still keep a clickable menu, because every text change rebuilds its menu. It shows minutes while running and seconds when paused. The native app removes this limit.
- PDFs attached inside the app are copied into the data folder, because the page can't see where a picked file lives.

## License

[MIT](LICENSE).
