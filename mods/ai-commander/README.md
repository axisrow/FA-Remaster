# AI Commander Mode

A mod of this fork (axisrow/FA-Remaster, issue 23): the player points at the ground, the Commander goes there. The
behaviour reference is the user's own **General of Dune** (Dune II - The Maker, the branch `feature/general-of-dune-observer`):
the AI plays the side and the human gives target-level orders with a key and a click. This is the first slice of it: one order,
the Commander alone. Not for play yet.

## What it does

- **Ctrl-G** turns the order mode on. A line at the top of the screen says so.
- **One left click on the ground** orders the Commander of the player's army to that point. Nothing is selected for it: the
  order is given by the mod, not by the player's selection. The game's own attack ping marks the point.
- The mode stays on for the next order. **Ctrl-G or Esc** ends it, as does anything else that ends a command mode (a change of
  the selection).
- It does not: hold a zone (a drag), take other units along, or play the side by itself.

## How it is made: Lua only, the engine untouched

| File | Part |
|---|---|
| `mod_info.lua` | a mod of the simulation and the interface (`ui_only = false`), switched on in the mods manager |
| `hook/lua/keymap/keyactions.lua` | the key action `ai_commander_order` |
| `hook/lua/keymap/keymapper.lua` | Ctrl-G in every key map where that key is free |
| `lua/order.lua` | the interface: the order mode (the game's `ping` command mode), the line on the screen, the order sent by `SimCallback` |
| `hook/lua/SimCallbacks.lua` | the simulation: `AICommanderOrder` moves the Commander of the army that asked by `IssueMove` |

Switched off in the mods manager, no file of it is read and the game is the game without it.

## How to load it

The mods manager lists a mod only when the program has mounted its folder. From the repository's `mods/` the program mounts by
itself `m28-variant` and its named fixes alone (`ui/app/main.cpp`), so today this mod is given by its folder:

    --mods-folder <the repository>/mods

then switched on in the lobby (Mod manager, among the game options). The launcher passes what follows `--args`. Until the engine
mounts every folder of its own `mods/` by itself, that option is the way; this mod changes no line of the engine for it.

## The key

G alone is the game's **Spread Attack** in its three key maps (default, hotbuild, alternative) and is left to it. Ctrl-G is free
in all three and is the mod's key. Options → Keys binds the action `ai_commander_order` to any other.

## Saves and replays

The mod is a mod of the simulation, so a game played with it names it in its save and its replay. A save made with the mod on
loads with the mod switched off in the manager: the Commander is where it was saved, and the loaded game has the mod on, as the
saved session had it.

## The check

`ui/tests/ai_commander.lua`, on a program that sees the mod's folder (`--mods-folder mods`), without a window. The key and the
click are the engine's own input events; the skirmish is launched from the lobby as a player launches one.

    moho64ui --init <init.lua> --own ui/data --mods-folder mods --prefs <a copy> --stage frontend --size 1920x1080 --quiet
             --no-world --lua ui/tests/ai_commander.lua --game-lua ui/tests/ai_commander.lua --lua-again --frames 60000
             --log out.log -- /mode on        (then the same with /mode off)

- **on** (29 checks): the mod found, switched on, launched; its hooks read in the game (`keymapper.lua`, `keyactions.lua`,
  `SimCallbacks.lua`); the key turns the mode on and the line has its words; the click queues one move order to the clicked
  point within a second with nothing selected; the Commander stands within 3 units of it; the key ends the mode and a click
  after that orders nothing; the game saved with the mod on, the mod switched off, that save loaded: the Commander where it
  was saved.
- **off** (12 checks): with the folder on disk and the mod off, no hook is read, the key and the click do nothing.
- With `-- /picture 1` and `--screenshot <file>` the program ends with the mode on and the picture shows the line.

Read on 2026-12-20 on a Mac, on the launcher's build: each `TEST done: 0 failed`. Not seen: the Commander's walk in a window
(a picture of the world needs one); the check reads its place instead.
