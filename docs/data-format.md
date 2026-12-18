# Data format

Ritmo keeps all its data as plain JSON files in one folder, the **data folder**. Data folders made by the earlier web pilot (v0.1.0) use the same files, so the Mac app opens them as they are.

Every file is written whole: first to `<name>.tmp`, then renamed over the old file, so a crash never leaves half a file behind. All files are UTF-8, indented with two spaces.

## Where things live

| Path | What it is |
|---|---|
| `~/Library/Application Support/Ritmo/config.json` | Points to the data folder. With the default data folder it sits next to the data files; with any other folder it's the only file outside it. |
| `<data folder>/settings.json` | Daily goals, timer lengths, active concurso |
| `<data folder>/subjects.json` | Every subject, its lessons and their topics, with progress |
| `<data folder>/sessions.json` | Every block of study time ever logged |
| `<data folder>/concursos/<id>.json` | One file per concurso: which subjects and lessons it uses, and its study cycle |
| `<data folder>/timer.json` | The running timer, so it survives a restart |
| `<data folder>/PDFs/<subject>/` | Copies of PDFs attached in the web pilot. The Mac app links PDFs where they are and doesn't copy them |

The default data folder is `~/Library/Application Support/Ritmo`, the same folder as `config.json`. Before 0.4.0 the default was `~/Library/Mobile Documents/com~apple~CloudDocs/Ritmo` (iCloud Drive › Ritmo); with no `config.json`, Ritmo still opens data found there. Any folder works, including one in iCloud Drive to share the data between Macs. Paths may start with `~/`.

## Conventions

- **Dates** are local calendar days as `YYYY-MM-DD` strings (never UTC). **Instants** are ISO 8601 strings (`start`) or epoch milliseconds (`timer.json`).
- **Ids** are short random strings. They never change once created; everything links by id.
- **Minutes** are whole numbers.
- Every top-level object has `"version": 1`. A future change to a file's shape raises its version, and readers convert older versions when they load them.

## config.json

```json
{ "dataDir": "~/Library/Application Support/Ritmo" }
```

## settings.json

```json
{
  "version": 1,
  "activeConcurso": "banco-do-brasil-agente-comercial",
  "goals": [
    { "from": "2026-12-16", "minutes": 40 },
    { "from": "2026-12-17", "minutes": 240 }
  ],
  "pomodoro": { "focus": 40, "short": 5, "long": 15, "longEvery": 4 }
}
```

- `goals`: the daily goal over time, sorted by `from`. A day's goal is the last entry whose `from` is on or before that day, so changing the goal never rewrites the past.
- `pomodoro`: minutes of focus, short break and long break; `longEvery` is how many focus intervals come before a long break. The daily target in intervals is `ceil(goal / focus)`.
- Older files may also hold `applied`, a list of one-off fixes already run. It can be ignored.

## subjects.json

```json
{
  "version": 1,
  "subjects": [
    {
      "id": "k3j9x2a",
      "name": "Conhecimentos Bancários",
      "aliases": ["Conhecimentos Bancarios"],
      "lessons": [
        {
          "id": "p0q8r1z",
          "title": "Estrutura do Sistema Financeiro N",
          "key": "1 estrutura do sistema financeiro n",
          "order": 1,
          "file": "~/Documents/My course/Conhecimentos Bancarios/1. Estrutura do Sistema Financeiro N.pdf",
          "state": 1,
          "studiedOn": "2026-12-18",
          "topics": [
            { "id": "t1", "num": "1.1", "title": "Introdução e Apresentação", "page": 3, "done": true, "prog": false },
            { "id": "t2", "num": "1.2", "title": "Sistema Financeiro Nacional - Teoria", "page": 4, "done": false, "prog": true }
          ]
        }
      ]
    }
  ]
}
```

Subjects belong to the person, not to a concurso, so progress carries over when the same subject appears in another concurso.

- `aliases`: other names the subject has had (folder names, earlier names). Imports match on `name` or any alias, ignoring accents and case.
- `key`: the lesson's order and normalized title, used to recognise the same lesson in a later import. Normalized means: accents removed, lower case, anything that isn't a letter or digit turned into a space, the word "bb" dropped.
- `file`: the lesson's PDF, or `null` for a lesson typed by hand.
- `state`: `0` not started, `1` studied, `2` reviewed. `studiedOn` is the day it first left `0`.
- `topics` (optional): read from the PDF's table of contents or typed by hand. A topic is not started (`done` and `prog` false), in progress (`prog` true) or done (`done` true). `num` may be empty and `page` may be `null`. When every topic is done, the lesson becomes studied. A lesson with no `topics` key was never scanned; an empty list means a scan found none.

## sessions.json

```json
{
  "version": 1,
  "sessions": [
    { "id": "s1", "date": "2026-12-17", "start": "2026-12-17T22:30:01.958Z", "minutes": 40,
      "subjectId": "k3j9x2a", "lessonId": "p0q8r1z", "label": "Conhec. Bancários",
      "kind": "timer", "planned": 40 },
    { "id": "s2", "date": "2026-12-16", "start": null, "minutes": 40,
      "subjectId": null, "lessonId": null, "label": "", "kind": "manual" }
  ]
}
```

- One entry per focus interval (`kind: "timer"`) or per block of time added by hand (`kind: "manual"`). Sessions are never changed after they're written, only deleted by the person.
- `date` is the local day the session started; totals per day, week and all time are sums of `minutes`.
- `planned`: the focus length when the interval started. `minutes < planned` means it was stopped early.
- `subjectId` and `lessonId` may point to things that were later removed; readers show those sessions without the link.
- `label`: the study-cycle item the session was started from, if any.

## concursos/&lt;id&gt;.json

```json
{
  "version": 1,
  "id": "banco-do-brasil-agente-comercial",
  "name": "Banco do Brasil – Agente Comercial",
  "folder": "~/Documents/My course",
  "subjects": [
    { "subjectId": "k3j9x2a", "lessons": ["p0q8r1z", "a7b6c5d"] }
  ],
  "cycle": {
    "days": [
      ["Português", "Conhec. Bancários", "Questões"],
      ["Vendas e Negociação", "Matemática", "Questões"]
    ],
    "pos": 0,
    "posDate": "2026-12-17"
  }
}
```

- `id`: the file name without `.json`, made from the name.
- `subjects`: the subjects this concurso uses, in display order, and the lessons of each that count toward its edital progress. A subject's lessons from other courses can exist in `subjects.json` without being listed here.
- Edital progress = lessons listed here with `state >= 1`, divided by all lessons listed here.
- `cycle.days`: the study cycle, one list of labels per day. A label links to a subject when it matches the subject's name (or the start of each word of it, so "Conhec. Bancários" matches "Conhecimentos Bancários"); text in parentheses is ignored. Labels that match nothing ("Questões") are activities.
- `cycle.pos` is today's day in the cycle (0 = D1). It moves to the next day when a new day starts after a day with any study logged; a day off doesn't move it.

## timer.json

```json
{
  "phase": "focus", "count": 1, "countDate": "2026-12-17",
  "endsAt": 1797549600000, "remaining": 0, "paused": false,
  "segStart": 1797547200000, "accum": 0, "startedAt": 1797547200000,
  "subjectId": "k3j9x2a", "lessonId": "p0q8r1z", "label": ""
}
```

- `phase`: `idle`, `focus`, `short` or `long`.
- Running: the phase ends at `endsAt`. Paused: `remaining` milliseconds are left and `paused` is true.
- Focus time actually counted = `accum` (time before the last pause) + time since `segStart` while running. Pauses don't count.
- `count`: focus intervals finished on `countDate`, used for the long break and the "interval N of M" label.
- If a phase ended while the app was closed, the next start finishes it as if it had ended on time.
