// WHAT: Runs a Lua test file in Fengari with ADDON_FILE set to the addon file under test.
// WHY:  WoW's Lua can't run outside the game; fengari runs the addon files under Node so they can be tested here.
//       ADDON_DIR lets a test load sibling files. (Copied from Global Alt Helper's tests.)
// Usage: node run.js <test.lua> <addon file.lua> [more]    the rest is given to the test as TEST_ARGS, one text
const fs = require('fs');
const path = require('path');
const { lua, lauxlib, lualib, to_luastring } = require('fengari');
const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);
lua.lua_pushstring(L, to_luastring(path.resolve(process.argv[3]).replace(/\\/g, '/')));
lua.lua_setglobal(L, to_luastring('ADDON_FILE'));
lua.lua_pushstring(L, to_luastring(path.dirname(path.resolve(process.argv[3])).replace(/\\/g, '/') + '/'));
lua.lua_setglobal(L, to_luastring('ADDON_DIR'));
// WHAT: TEST_DIR is this folder, with a trailing slash. WHY: Tests dofile the shared harness.lua from it (#26).
lua.lua_pushstring(L, to_luastring(__dirname.replace(/\\/g, '/') + '/'));
lua.lua_setglobal(L, to_luastring('TEST_DIR'));
// WHAT: TOC_FILES is the .toc's Lua files in load order, one per line ('' when there is no .toc beside the addon file).
// WHY:  test-twoplayers.lua loads the whole addon, and fengari can't open files from Lua (#50).
const toc = path.join(path.dirname(path.resolve(process.argv[3])), 'CollectorsCodex.toc');
const tocFiles = fs.existsSync(toc) ? fs.readFileSync(toc, 'utf8').split(/\r?\n/).map(l => l.trim()).filter(l => /^[^#].*\.lua$/.test(l)) : [];
lua.lua_pushstring(L, to_luastring(tocFiles.join('\n')));
lua.lua_setglobal(L, to_luastring('TOC_FILES'));
// WHAT: What follows the addon file on the command line. WHY: win-rates.lua is told what to play (#59); tests ignore it.
lua.lua_pushstring(L, to_luastring(process.argv.slice(4).join(' ')));
lua.lua_setglobal(L, to_luastring('TEST_ARGS'));
const st = lauxlib.luaL_dofile(L, to_luastring(path.resolve(__dirname, process.argv[2]).replace(/\\/g, '/')));
if (st !== lua.LUA_OK) { console.log('ERROR', lua.lua_tojsstring(L, -1)); process.exit(1); }
