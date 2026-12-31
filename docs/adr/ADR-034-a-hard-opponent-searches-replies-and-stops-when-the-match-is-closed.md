# ADR-034: A hard opponent searches replies over frames, and stops when the match is closed

## Status

Accepted

## Context

An easy opponent tries at most 45 moves, but one who also looks at replies tries up to 1,800, and more near the end. In one
frame that could freeze the game. PRD-004 also wants a match to close in combat. Until now the opponent's card still landed
while the window was closed, so a longer search would have run on during a fight.

## Decision

- An opponent's entry says whether he plays `hard`. A hard one looks at his move and the best answer to it, and to the end of
  the board with five or fewer empty tiles. Luck only chooses between equally good moves.
- He sees the player's hand, as the player sees his: both are open on the page.
- `CardOpponent.lua` stays free of game calls and takes an optional `pause`. The match page runs it as a coroutine, 4 ms per
  frame, during the 1.2 seconds the opponent waits anyway. The pause helper is in Core and shared with the set build (ADR-024).
- Closing or leaving the match page, giving up or a new match drops the search, and no card lands. Opening the page again
  starts his turn from the beginning.
- `tests/win-rates.js` measures how often each opponent is beaten, with the addon's own rules. It is run by hand.

## Alternatives Considered

- **Keep thinking while the window is closed:** the match would be further along on return, but it works during a fight and
  the player misses the move.
- **Keep a half-done search for later:** saves at most a few hundredths of a second and is one more state to get wrong.
- **Three moves ahead from the start:** stronger, but many times slower.

## Consequences

- Measured in the game in one match: 1 to 21 ms of thinking a turn, longest frame 6.6 ms. There is room for deeper thinking.
- Hard play is a big step. With five points each, a new player beats the hard trial opponents 10 to 22% of the time and
  William Pestle, who is easy, 67% (60 matches each). Early opponents should mostly be easy (#65).
- 5-5 counts as level in the search; it doesn't look into sudden death.
- Plate opponents can't be measured until plate sets are painted (#55).
- No opponent in the game plays hard yet; that starts with #62.
