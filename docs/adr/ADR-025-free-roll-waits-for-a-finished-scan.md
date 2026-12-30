# ADR-025: The free roll waits for a finished item scan and records which one it used

## Status

Accepted. Narrows ADR-006, which says when the free roll runs only as "once, at install".

## Context

The free roll grades every set piece already collected, once. It works from the sets built from GAH's item scan. In
0.1.0 it marked itself done after its first run, whatever that run found. GAH saves items while its first scan is still
running, and sets the scan time only at the end.

On Retail a first scan covers about 110,000 items. A player who opened the Codex before it finished got a free roll
over few or no sets, and the rest of the collection could never be graded (#46).

## Decision

- **The free roll waits until GAH has a scan time**, so it runs on the sets of a finished scan. While it waits, the
  Codex prints one chat line per session saying so.
- **It saves the scan time it used** (`freeRollScan`) beside `freeRollAt`. A roll with a saved scan time is done for
  good, also when it graded nothing.
- **A 0.1.0 roll that graded nothing runs once more.** It is recognised by having no saved scan time and no piece first
  graded at the install time. Existing grades are never changed.

## Alternatives Considered

- **Not marking an empty roll as done:** simpler, but an account with nothing collected would later get free grades for
  pieces it obtained after install.
- **Running it again for every 0.1.0 account:** would repair partly complete rolls too, but could give free grades to
  pieces collected since.
- **Asking GAH whether a scan is running:** GAH doesn't save that, and the Codex reads only its saved data.

## Consequences

- A player who stops the first scan and never finishes it gets no free roll, only the chat line.
- A 0.1.0 roll that was only partly complete isn't repaired.
- GAH keeps the old scan time during a full rescan, so a first free roll in the middle of an interrupted one can still
  miss pieces.
