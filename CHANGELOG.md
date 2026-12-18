# Changelog

## Unreleased

- macOS app, milestone 1: menu bar timer with seconds and a working menu, notifications, and the Today window, sharing the web version's data folder.
- macOS app, milestone 2: Edital, History and Settings tabs, topics read with PDFKit, PDFs attached by their real location (no copies), app icon.
- macOS app: lessons can be renamed, numbers in Settings can be typed, and the app icon now matches the web version's (rust tile, progress ring, italic R) and is declared in Info.plist.

## 0.1.0 — 2026-12-17

First version, the web pilot (`web/index.html`).

- Import a course folder: one subfolder per subject, numbered PDFs as lessons, with subject names matched to existing subjects so progress carries over between concursos.
- Edital view: lessons as not started, studied or reviewed; progress per subject and overall.
- Topics read from each PDF's table of contents (numbered or not), or added by hand; each topic is not started, in progress or done.
- Add, rename and remove subjects; add lessons from PDFs or by name; attach a PDF to a lesson.
- Pomodoro timer with focus, short and long breaks; pause, resume, stop and log; left click on the ring to start or pause, right click for a menu; Space to pause.
- Menu bar item with the time and a menu; notifications at the end of each focus and break.
- Daily goal in hours and minutes, kept per day.
- Seven-day study cycle with the next lesson of each subject.
- History: daily chart against the goal, time per subject, all-time total, streak, sessions with manual entries.
- Data as JSON files in a chosen folder, documented in `docs/data-format.md`.
