# Documentation Zones

The tagged zones that `/update-docs` keeps current in `docs/architecture.md`, `docs/summary.md` and `README.md`.
Each zone sits between `<!-- KEY:START -->` and `<!-- KEY:END -->` markers. Text outside the markers is never changed.

## docs/architecture.md

| Zone | What it covers | What changes trigger it |
|---|---|---|
| `ARCH:modules` | The addon's files in .toc load order and what each depends on (Mermaid flowchart). | An addon file is added, removed or reordered, or a module starts or stops using another. |
| `ARCH:data-sources` | What is read from Global Alt Helper and AllTheThings, through which bridge, and the read-only rule. | A bridge reads something new, or a new outside addon or game API becomes a data source. |
| `ARCH:saved-data` | The shape of `CollectorsCodexDB`: each top-level table, its owner module and what it holds. | Saved data gains, renames or drops a table or field, or a one-time move is added. |
| `ARCH:piece-pipeline` | From a loot, quest, craft or vendor signal to a graded piece, and everything a new grade updates. | Piece tracking, grading, or what a new grade feeds (records, streak, season, luck, popup) changes. |
| `ARCH:community` | The channel roster and whisper handshake, the send queue, and the table of message kinds. | A message kind is added or changed, or the transport, queue or sync changes. |
| `ARCH:pages` | The window, its tabs in order, the tabless pages and the Community views. | A page, tab or Community view is added, removed or reordered. |
| `ARCH:testing` | The fengari unit tests, the accidental-globals check and the real-data pass. | The test runner, a test pass or the test setup changes. |
| `ARCH:limitations` | Known limits and unverified paths. | A limit is found, fixed or checked in game. |
| `ARCH:feature-inventory` | Feature → files → ADRs table. | Any user-facing feature is added or changed. |
| `ARCH:adr-index` | Every ADR in `docs/adr/` with a one-line description. | An ADR is added or superseded. |

Human-authored, never touched: none (the System Overview is rewritten only by hand).

## docs/summary.md

| Zone | What it covers | What changes trigger it |
|---|---|---|
| `SUMMARY:current-state` | Plain-English description of everything shipped. | Any user-facing capability ships or changes. |
| `SUMMARY:in-progress` | One subsection per PRD still in progress. | A PRD starts, or one is completed. |

Human-authored, never touched: **Vision**.

## README.md

| Zone | What it covers | What changes trigger it |
|---|---|---|
| `README:current-capabilities` | Short bullet list of shipped user-facing features. | Any user-facing capability ships or changes. |

Human-authored, never touched: every other section of the README (intro, requirements, installing, using it,
development).
