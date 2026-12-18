# Changelog

## 0.4.0 — 2026-12-18

- First-time setup in the Mac app: when the data folder has no Ritmo data, a setup screen asks for the data folder, the daily goal and the first concurso, with an optional course folder to import. The web version is no longer needed to start. If the folder Ritmo was set to use turns up empty (for example, iCloud Drive still downloading), the setup screen says so and offers Check again before setting up anew.
- New default data folder: `~/Library/Application Support/Ritmo`, Apple's place for files an app manages, instead of the iCloud Drive root. Choosing a folder in iCloud Drive still works for sharing data between Macs. Existing setups keep their folder, and with no `config.json` Ritmo still opens data in the old iCloud Drive › Ritmo.
- Today: a GitHub-style grid of study days under the edital progress, one column per week, as many weeks as fit. The colour shows how much of that day's goal was met; hover a day for its time.
- App icon: back to the dark tile of the web version, with the same ring and R.
- Bundle ID is now `com.eloymelo.ritmo.mac`, so notifications show the app icon. macOS keeps the icon an app had when it first asked for notification permission, and the earliest builds had none. Ritmo asks for permission once more after updating, and a Language choice other than System needs picking again.
- Starting the timer does nothing until there's data, so no stray `timer.json` is written into an empty folder.

## 0.3.0 — 2026-12-18

- Brazilian Portuguese translation of the macOS app: tabs, buttons, Settings, the menu bar menu and tooltip, notifications, times (1h 20min) and dates.
- Settings › Language: System, English or Português, with a Restart Ritmo button. It's the same per-app setting as System Settings › General › Language & Region. Subjects, lessons and topics are not translated.
- Menu bar: only the icon while the timer is idle; today's time and goal are in its tooltip.

## 0.2.0 — 2026-12-17

First native macOS version (`macos/`), sharing the web version's data folder.

- Menu bar timer with seconds and a working menu, and notifications with the system sound.
- Today: the timer ring, subject and lesson pickers, today's goal, edital progress, total time and the study cycle.
- Edital: lesson states, three-state topics read with PDFKit or typed in, PDFs attached where they are (no copies), adding, renaming and removing subjects and lessons.
- History: filters, a daily chart against the goal, time per subject, sessions with time added by hand.
- Settings: goal and timer (typed or stepped), cycle, concursos, folder import, data folder, and deleting subjects no concurso uses.
- App icon matching the web version's.
- `install.sh` builds and installs the app; `make-dmg.sh` and the Release workflow build a DMG.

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
