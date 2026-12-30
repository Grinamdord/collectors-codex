# ADR-030: A card is stored pictures in layers, with the text drawn by the game

## Status

Accepted

## Context

The owner wants painted people, not game models (PRD-004). Addons can't download anything while the game runs, so every
painting must ship with the addon. A card also shows things that differ between players or change: the edition, the
grade, and later its numbers. About 540 sets could have a card.

## Decision

- A card is drawn from layers: a body for the armour type (JPEG), the painting (JPEG), a metal frame for the edition and
  a badge for the armour type (PNG, see-through), then the texts by the game.
- Paintings are stored at 512 by 512, squeezed from 3 to 2, and stretched back when drawn.
- File names always carry their extension; the game needs it for PNG.
- Only the cards in view have frames, so only their paintings are loaded.

## Alternatives Considered

- **Whole cards as finished pictures:** one picture per set and edition, and numbers could never change.
- **Uncompressed TGA:** known to work, but 1 MB a painting; 538 paintings would be 538 MB instead of about 38 MB.
- **3D models of the player's character in the set:** worked in Forever, but the owner wanted unique art.

## Consequences

- Seen working in Forever on 2026-12-30 (client 1.60.1): JPEG and PNG both show, and the see-through parts are right.
- A picture whose sides aren't powers of two, or that is missing, shows as a green or empty square without an error, so
  the test run checks every picture's presence and size, and that none is spare.
- `build-release.ps1` packs the pictures git knows in `media/cards`. The first 43 add about 2.5 MB.
- New pictures load only after a full restart of the game.
- The original paintings and the script that makes the layers are in `prototypes/card-art`, which isn't in git.
