# ADR-004: Set progress is found by comparing count snapshots

## Status

Accepted

## Context

The set-progress popup (#19) has to say which sets a newly learned look counted toward. The game's
`TRANSMOG_COLLECTION_SOURCE_ADDED` event gives only an appearance source number. On WoW: Forever, ATT tracks many
looks under Forever's own source numbers, and in "looks" mode one look can count for pieces in several sets through
other items that share it.

## Decision

The event is only a trigger. The Codex takes a snapshot of every set's owned count 8 seconds after login (outside
combat). After a look is learned, it waits 3 seconds for more, which a new look restarts, and waits for combat to
end. It then re-checks owned pieces the way the Album does (ADR-002), compares every set with the snapshot, shows
the sets whose count went up, and takes a new snapshot. Counts taken under a different counting mode or minimum set
size are never compared.

## Alternatives Considered

- **Translate the source number to item numbers** (ATT's `sourceID` field, or the game's source info), then look up
  their sets. Faster, but a second translation path next to ADR-002's, and one more place to get Forever's numbers
  or shared looks wrong.
- **Check after every loot or purchase instead of the event.** Not needed: the event does fire on Forever (ATT uses
  the same one), confirmed in game.

## Consequences

- The popup and the Album always agree, because both use the same check.
- Each popup costs one full re-check of owned pieces, a few thousand lookups. That's why it waits out combat and
  batches looks learned close together.
- The first snapshot builds the set list shortly after login, a brief one-time cost. A look learned before the first
  snapshot isn't announced.
