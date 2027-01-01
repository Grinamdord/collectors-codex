# Collector's Codex

A World of Warcraft addon for **WoW: Forever** (12.x engine), a companion to **AllTheThings (ATT)** and **Global Alt
Helper (GAH)**. Design: [docs/prd/archive/PRD-001-collectors-codex.md](docs/prd/archive/PRD-001-collectors-codex.md) (complete). Tasks:
GitHub issues on Grinamdord/collectors-codex, mirrored in `docs/issues/`.

## Rules
- Keep this project isolated from the owner's other workspaces (GAH is read for reference only; never edit it from here).
- WoW runs **Lua 5.1**: no `goto`, no integer division `//`, no bit operators.
- Check every new WoW API against **12.x restrictions**. The combat log (CLEU) is forbidden. Also check what it returns
  in **both games** before building on it: on Forever, `UnitName("player")` gives only part of a two-part name, and
  on Retail names can carry a realm. Use `Comms.lua`'s name functions for anything sent or compared.
- **Don't copy code** from The Fishing Log or Overlord ("All Rights Reserved"); ideas only. GAH's code is the owner's own.
- Read GAH's saved data **only** through `GahBridge.lua`, and never write to it. Read ATT **only** through
  `AttBridge.lua`, also read-only.
- `SetCatalogue.lua` is a Lua copy of GAH's `web/sets.js` grouping; change both together (`--real` compares them).
- No globals except the saved data (`CollectorsCodexDB`), `SLASH_COLLECTORSCODEX1`, the compartment hooks and named
  frames; the test run checks this.
- Character names must not appear in code, comments, tests or docs (the repository is public).
- What/Why comments on all code.
- New addon **files** load only after a full client restart; changes to existing files load on `/reload`.
- The addon folder is linked into the game's `_forever_\Interface\AddOns` as a junction, like GAH.

## Operational Commands
- Tests: `node tests/run-all.js` (from the repository root). Needs fengari (`npm install` in `tests/`, or the copy in
  the home folder's `node_modules`).
- Real-data pass: `node tests/run-all.js --real` also builds the sets from this computer's saved GlobalAltHelper.lua
  and checks they match GAH's `web/sets.js` (a GlobalAltHelper checkout beside this repo, or `GAH_WEB`). Prints the set count.
- Opponents' win rates (by hand, some minutes for everybody): `node tests/win-rates.js [matches] [name ...]`; names measure only those. Run it after changing card numbers,
  match rules or an opponent.
- No linter; the run includes an accidental-globals check of every file the .toc loads.
- Release zip: `powershell -ExecutionPolicy Bypass -File tools\build-release.ps1` writes `dist/CollectorsCodex-<version>.zip`
  (the .toc, the files it loads, the icon, LICENSE). The owner uploads it to CurseForge by hand (Beta, Forever
  1.60.1); it also goes on the GitHub release. CurseForge page text: `docs/curseforge-description.md`.
  Before building, raise the version in **both** the .toc (`## Version`) and `Core.lua` (`ns.VERSION`), search the
  repository for the old number, and run the tests, which fail if the two differ.

## GitHub
- The user `.gitconfig` sends github.com sign-ins to `gh`, which is logged in as a read-only account, so a plain
  `git push` or `git credential fill` gets no Grinamdord password. Override the helper for that one command (Bash
  tool); never change the config.
- Push as Grinamdord through the Git Credential Manager:
  `GIT_TERMINAL_PROMPT=0 git -c credential.https://github.com.helper= -c credential.https://github.com.helper=manager push origin master`
- Issue and label writes use the Grinamdord token, passed as `GH_TOKEN` for that one command (never printed or
  saved). Check `gh api user -q .login` says Grinamdord. The token comes from:
  ```
  printf 'protocol=https\nhost=github.com\nusername=Grinamdord\n\n' | GIT_TERMINAL_PROMPT=0 git -c credential.https://github.com.helper= -c credential.https://github.com.helper=manager credential fill | sed -n 's/^password=//p'
  ```
