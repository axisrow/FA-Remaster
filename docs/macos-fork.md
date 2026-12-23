# FA Remastered on a Mac: this fork's notes

From the fork (axisrow/FA-Remaster), 11 to 13 December 2026. The parent's README keeps its own text; what was
built and run on a Mac is written here, in a file of this fork's own, so that a merge of the parent's changes
meets no conflict. The four changes that make the program build and run on a Mac are in the parent's `main` since
11 December 2026, as the maintainer committed them ([pull request 17](https://github.com/invictus-1/FA-Remaster/pull/17)):
`std::numeric_limits` in place of `FLT_MAX` and `FLT_EPSILON` in two files of the renderer; the `-mcpu=x86_64_v2`
flag only where the target is x86-64; operator new and delete not replaced on Apple; and a character a face has
not taken from the game's Arial. This fork has them as he wrote them, and differs from the parent in this file, the launcher, one line of the README and
the lines that make a saved game work on a Mac (below). What this fork had mended on its own for a day or two — the
pointer nobody reported (his issue 19), the music, the other cameras, the camera spots and the recall's reason after a
load (his issue 20), the screen after a load, the hold of a loaded game's view until the world shows, the minimap's
frame — the author made his own: the first on 17 December 2026, the last three on 19 December 2026, after the fork's
requests to him (the parent's 22 to 25: the ideas of 23 to 25 taken, his way; 22, saving on a Mac, open when this was
written). The fork took his at its syncs of 18 and 19 December 2026 (`25b15876`, `1ce7fb33`, `7d6764e3`), and its own
versions of the last three are gone since the last of them.

## What ran on a Mac

The machine: a MacBook Pro 14-inch with an Apple M5 chip (10-core CPU: 4 performance and 6 efficiency cores,
10-core GPU), 24 GB, macOS 27.0.1; the game's files are FAF's game data, version 3840.

- The simulation (`moho64`), built and run on the Mac on 11 December 2026, read the game's files and compiled
  every script of them (`--check-lua`: 8,002, none failed). It has not played a replay there, and whether it is the
  Windows build's beat for beat is not known.
- The renderer's Vulkan backend first ran on a Mac on 11 December 2026, in the game's window, through MoltenVK.
- The game with its interface (`moho64ui`) ran on 11 December 2026: its window opened and drew the main menu,
  and its font test (`ui/tests/font_fallback.lua`) passed; the map behind the menu was loaded (the log counts its
  5,182 objects). A game has been played on it since, with sound and in Russian (the parent's README gives the
  report), and since 16 December 2026 a game is saved and loaded there too (below).

## Building on a Mac

CMake and pkg-config are not on that Mac, so the repository's own scripts are used. They need Python and Zig:

    python3 -m venv /tmp/fa-venv
    /tmp/fa-venv/bin/pip install ziglang
    /tmp/fa-venv/bin/python tools/build_zig.py --out build-zig-arm
    /tmp/fa-venv/bin/python ui/build_ui.py --sdl-lib /opt/homebrew/opt/sdl3/lib --out build-ui-arm

`ziglang` 0.17.1 was used (the parent's README names 0.16.0 for its Linux line). macOS clears `/tmp` of what was
not used for three days, and the package went that way on 16 December 2026, its folder left behind:
`/tmp/fa-venv/bin/pip install --force-reinstall ziglang==0.17.1` brings it back. `--sdl-lib` says where Homebrew's
SDL 3 is, which pkg-config would tell the script on a machine that has it. Homebrew's `sdl3`, `vulkan-loader` and
`molten-vk` are what the game needed on 11 December 2026. The simulation builds for Rosetta as well
(`--target x86_64-macos --out build-zig-x64`), and that program starts. Since the Metal backend (below, "The picture by
Metal") `ui/build_ui.py` builds the program on a Mac with Xcode's own compiler, Apple clang, when it is on the path; the
two lines are the same, and Xcode's command line tools are to be installed.

## Running it

The program opens the Vulkan loader and the shader compiler by their bare names (`libvulkan.1.dylib`,
`libdxcompiler.dylib`) and does not start without the compiler: so `DYLD_LIBRARY_PATH` names Homebrew's folder and
the folder of `moho64ui`:

    DYLD_LIBRARY_PATH=/opt/homebrew/lib:<the folder of moho64ui> <the folder of moho64ui>/moho64ui --init <init.lua> --window

Without it the program stops with exit code 3, and its log says "the shader compiler is missing: libdxcompiler.dylib".
Microsoft's releases of the DirectX Shader Compiler have no macOS library; LunarG's Vulkan SDK for macOS has one
(`libdxcompiler.dylib`), which goes beside the program.

### The launcher

To start it as a program, from Spotlight or from Steam's list of outside games:

    python3 tools/macos_launcher.py "<the game's folder>" --build build-ui-arm

writes a launcher into that folder and a shortcut into `~/Applications`, which Spotlight finds by "FA Remastered"
and by "Supreme Commander" alike; the launcher sets the variable above itself (`tools/macos_launcher_test.py`
checks what it writes).

## Checks that work on a Mac

`moho64ui` needs the variable above in each of these. `<init.lua>` is the game's init file (FAF's `init_faf.lua`,
for one).

- Do the scripts compile: `build-zig-arm/moho64 --init <init.lua> --check-lua` — on 13 December 2026: 8,002 files,
  0 failed.
- The font stand-in: `build-ui-arm/moho64ui --init <init.lua> --stage setup --size 1920x1080 --lua
  ui/tests/font_fallback.lua --frames 8 --log out.log -- /fontfiles` — 7 checks, 0 failed. The pixel checks are made
  only behind `/fontfiles`: they hold where the program draws the font files itself, a Mac among those places.
- The window: `build-ui-arm/moho64ui --init <init.lua> --window --frames 300 --screenshot menu.png --log out.log` —
  the menu in Russian, the log saying `Vulkan on Apple M5` and ending with `closed in order`. (`--screenshot` draws the
  interface alone, without the world; a picture of the screen, `screencapture -x`, is what shows the world.)
- A game: `--stage setup --session <a game's configuration> --game-lua ui/tests/ai_game.lua --window`. No such file is
  in the repository; one is made by running `ui/tests/lobby_slots.lua` (the lobby driven as a player drives it, up to
  Launch Game) without a window, with `--session-out <file>`, `--maps ui/tests/maps` and `--frames 900 --no-world`: 0
  failed on 16 December 2026 with the English copy of the preferences. On the Russian interface that test stops at
  English captions (seven checks), the game being well. In the file `ScenarioFile` can name another map.

The same day, over the tree of the parent's `main` at `45d29fda` merged into the fork, both builds were made
again: `moho64` 126 of 126 objects, `moho64ui` 308 of 308 (128 and 310 with the two files of this fork below). On 19
December 2026, over his `1ce7fb33` merged into the fork, both again: 129 of 129 and 329 of 329.

## Saving a game on a Mac

A saved game is the game's own block of memory written to a file (`docs/save-load.md`), so three things were
wanting on a Mac. This fork adds them; the parent's text stands as it is, with lines added only.

1. `core/sim_heap.cpp`, `Open()`: the block is mapped at its address without `MAP_FIXED_NOREPLACE`, a flag Linux has
   and macOS refuses (`EINVAL`; the engine's code gives `0x100000` in its place). The address itself,
   `0x200000000000`, a Mac gives as it is.
2. `src/app/new_delete_macos.cpp`: operator new and delete for a Mac, compiled beside the engine's `new_delete.cpp`,
   which stays nothing on Apple. Where a thread works in the block, new takes its memory there, as in the engine's
   file; elsewhere it is `malloc`, not mimalloc, because macOS's own code gives back by `free()` what it took by
   `new` (that is what ended the first window in abort() on 11 December).
3. `src/app/start_macos.cpp`: a program that finds itself loaded at a random offset (as macOS loads every program)
   starts itself again without it, waits for that one and ends with its status. The file of a saved game holds the
   address of a function of the program, and the saved memory holds pointers into its code, so the program that
   reads the file has to stand where the one that wrote it stood. Without this the same program refused the game it
   had saved ("it was saved by another build of the program"). It is started again once only: the flag is the
   system's own and in no public header, so another macOS, the Rosetta build or a debugger may not keep it. The first
   process puts `MOHO64_MACOS_ONCE_MORE` in the second's environment, and a process that has the variable and is
   shifted still goes on without starting a third, saying so on stderr. The variable set beforehand switches the
   second start off, as under a debugger.

`ui/app/game_session.cpp` no longer says on a Mac that saving does not work there: its reason is the engine's own, and
one of this fork's where the start is shifted (the process that was not started again, or could not be). No later
start would read a game saved there, so the Esc menu's Save is greyed with the reason, as where the block of memory
is taken.

A saved game is read by the same build on the same Mac only (the file is sealed with the install's key and holds
the program's hash), as on Windows. To see it work, on a copy of the preferences (`--prefs`; the language `EN`, where
a test compares English words), after the fashion of 30 game seconds:

    moho64ui --init <init.lua> --prefs <a copy> --stage setup --session <a game's configuration> --seed 7 \
             --game-lua ui/tests/saved_game.lua --frames 200000 --log save.log -- /savecase save
    moho64ui --init <init.lua> --prefs <a copy> --stage frontend --lua ui/tests/saved_game.lua \
             --game-lua ui/tests/saved_game.lua --frames 200000 --log load.log -- /savecase load

On 16 December 2026 the five cases of that test passed on a MacBook Pro 14-inch with an Apple M5 chip (10-core CPU:
4 performance and 6 efficiency cores, 10-core GPU), 24 GB, macOS 27.0.1: `save` (33.9 MB, half a second), `load`,
`ingame`, `dialog` and `blocked` (which needs `MOHO64UI_SAVES=taken`), each `TEST done: 0 failed`. `ingame` runs
right after `save`, and it and `dialog` want what the lab's suite puts beside the saved games: a file
`damaged.SCFASaveGame` (the quick save with one byte changed) and a folder named `In The Way.SCFASaveGame`. With
`--prefs` they lie in `<that folder>/savegames/<the profile's name>/`. Both are to be made anew for a build: a `damaged`
left by an earlier one is refused as `WrongVersion` before its damage is seen, and `dialog` wants no `Dialog Test` yet,
for the game's dialog asks before it overwrites a file (seen on 17 December 2026: one line of each failed so).

The same day, on the build of the start made once only (`15df6d95`): `save`, `load` and `blocked` with
`MOHO64UI_SAVES=taken` passed again, and `blocked` passed with `MOHO64_MACOS_ONCE_MORE=1` in the environment, by the
other reason (one process of the program where a usual start has two, and the message on stderr). `moho64` did the
same in a usual start and with the variable, for Apple Silicon and under Rosetta: `--check-lua` 8,002 scripts, 0
failed each time. Under Rosetta the second start is made too and stands at its linked addresses, some seconds after
the first: that is how long Rosetta takes to start a program.

## The screen after a load

**The screen after a load is the author's own since 19 December 2026**: `0d483ed1`, the idea of this fork's request to
him (the parent's 25), made his way — `ui/data/lua/savedgame.lua`, "The game's screen", and the hook of `gamemain.lua`.
His `ui/tests/saved_game.lua` checks it, and his `docs/ui-saveload.md` says what he keeps. What the fifth sync loses of the
fork's screen: the build mode; the chat window's being open; the scroll of the construction panel's second list
(`secondaryChoices` of `construction.lua`); and a command mode of a kind his leaves out (a cheat's, a build template's, or
any but an order's and a build's: the fork's kept any whose data a save can hold). What it gains: the panels under a hidden
interface, which the fork's did not. At the fork's sync of that day (`7d6764e3`) his came in and the fork's own files went:
`ui/data/lua/savedscreen.lua` and `ui/tests/saved_screen.lua`. What follows is how this fork kept the screen for two days
before, kept for the record, with what was read on a Mac.

The engine's saved game keeps the cameras, the control groups, the map split, the camera spots and positions, the reason
a recall cannot be asked for and the music — the author's own since his `25b15876`, after his issue 20 — and until his
`0d483ed1` left the rest of the screen (`docs/ui-saveload.md` as it stood until then: "Lost and not needed: the current
selection (as in the original)"). This fork kept the screen from 17 December 2026: `ui/data/lua/savedscreen.lua`, its
own file, called by two lines added to the engine's `ui/data/lua/savedgame.lua`, each inside a `pcall`, so that neither
a save nor a load could be broken by it.

What comes back after a load: the units selected; the command mode with its data (a build order chosen, and the like) and
the build mode; the construction panel's view (the build view, the attached units or the enhancements), its tab and its
scroll; every panel as it was, collapsed or shown (the menu bar, the multi-function panel, the economy panel, the score
panel, the avatars, the control groups, the objectives); the minimap; the idle list that was open; the reclaim labels;
the interface hidden; the game's speed; and the chat window with its recipient, its pin and its log. (The cameras with
the split screen's, the camera spots, the recall's reason and the music, the track that played and the place in it, come
back by the engine's own `savedgame.lua`: the parent's.)

What does not come back: the Esc menu and the dialogs opened from it (a game saved from the menu is to go on after the
load); what belongs to the pointer (the unit card under it, the ghost of a building being placed); the objectives' and the
transmissions' logs; the sounds that were playing, a cue heard once or a voice line; and, with the interface hidden at
the save, which of the panels under it were collapsed (the game keeps no such state then either). The minimap is not put
into such a save either: under a hidden interface its window is taken in and its state reads as off whatever the
player chose; the preference `stratview` holds it, and the loaded game makes the minimap by it.

All of it is put back at the end of the interface's opening animations: the first frame at which the interface is no longer
hidden after the load (the game's `HideGameUI('off')` sets its flag first and shows every panel in that call). While the
interface is hidden a new selection builds no orders and no construction panel, and those animations show every panel.
`/noscreen 1` after `--` makes a save without the screen; a save that has none is loaded with nothing put back.

**The camera** is the engine's own to put back (`savedgame.lua`), and was put back exactly in every check — yet after a load
made the player's way it stood elsewhere, at the same zoom. The cause was the engine's: until the first mouse event a new
interface reads the pointer at the screen's top-left corner (`UiManager::mouseX` and `mouseY` start at 0, 0), and from its
first frame to the end of the opening (3.5 s, under the loading picture and the animations) the main view already answered
the screen's edge, so in a full screen the camera slid away at about 120 units of the map a second (84 at the zoom of that
save), all of it unseen ([the author's issue 19](https://github.com/invictus-1/FA-Remaster/issues/19)). Two rules mend it,
each where its cause is:

- *A pointer the interface was not told of moves nothing* — the author's own rule since his `6765493a`: `UiManager::mouseKnown`
  and `mouseHeard` (`ui/maui/control.h`), false until a mouse event, and every reader of the pointer's place asks it (the edge
  in `AdvanceCamera`, the view asked what lies under the pointer, its cursor information, the right-click order); and a live
  window tells a new interface where the pointer stands (`PointerStands`, `ui/maui/input.cpp`: as the original asked the
  system for it), so the edge does answer a pointer that rests there. His test is `ui/tests/edge_pointer.lua`: on a Mac,
  without a window, 12 checks, 0 failed. This fork had its own lines for the edge alone (`[mousereported]`, its requests
  12 and 14); they were dropped at its sync of 18 December 2026 for his.
- *A loaded game's views stay still until the world shows* — the author's own since 19 December 2026: `cad8e782` and
  `8fab007b`, the idea of this fork's request to him (the parent's 24), made his way. The game locks the view as it makes
  the screen (`gamemain.lua`: `CreateUI`) and unlocks it at its first frame (`OnFirstUpdate`), 1.5 seconds before its
  cover begins to fade; and the engine's restore of a split screen makes the views anew, which take input at once. So a
  pointer that does stand at the edge of a full screen when a game loads, or an arrow key held, took the camera away
  unseen (the author measured 662 world units, to the map's edge; this fork 544). His `savedgame.lua`
  (`HoldViewsUnderCover`) locks the views at the load and lets them go once the world shows (the cover begins to fade;
  at the latest 5 seconds on), not into a film the game plays nor where the game's scripts locked them meanwhile. His
  test is `ui/tests/load_edge.lua`. Read on a Mac on the build of the fifth sync: without a window, `left` and the split
  one: the camera moved 0.00 until the fade began at 1.52 s, and the views took input at 1.53 s, the next frame; in the
  game's window through the launcher: moved 0.00, the fade began at 1.50 s and the views took input at 1.65 s, nine frames
  on, which fails his line's bound of 0.1 s and nothing else. Why a window takes nine frames there is not read: his test
  stamps both moments on the first frame each is seen. (For two days this fork kept the views locked by a hook of
  `worldview.lua` until the interface was shown; gone since the fifth sync.)

(For some hours on 17 December the first mend of this fork did otherwise: the views stayed locked after the showing too,
until the mouse moved, and the arrow keys were not answered; and the camera was put back once more at the showing. Both
are gone.) A new game is not touched: its camera starts over the map's middle as far out as it goes, where the edge
cannot move it.

**The music** is the author's own to keep now: the battle's or the peace's, the track that played and the place in it,
and a battle's clock going on. FAF's `UserMusic.lua` keeps which in its own locals, which a load makes anew; the first
frame of any game starts the peace (`gamemain.lua`: `OnFirstUpdate`), so a battle saved came back with the peace's cue.
And neither of its two cues is one track: `Battle` holds four (`Music#0`, `#2`, `#5`, `#8`) and `Base_Building` five
(`Music#1`, `#3`, `#6`, `#7`, `#9`), of which the engine takes one at random at every play, so a load, which starts the
music anew, played another track of the right mode, from its beginning. Read here on 17 December 2026 and filed as
[the author's issue 20](https://github.com/invictus-1/FA-Remaster/issues/20). Mended in this fork first (lines marked
`[soundwave]` in the engine's sound files and a hook of `UserMusic.lua`: its requests 12 and 14), and by him the next day
(`54917b62`, `7d82f71a`): the engine's `SoundSystem::Where` and `PlayFrom`, the mixer's `Where` and `SetWhere`, and for
scripts `moho64ui_SoundWhere(handle)` and `moho64ui_PlaySoundFrom(params, wave, seconds)`; his hook of `UserMusic.lua`
(`RemasterMusicToSave`, `RemasterMusicFromSave`); the part in `savedgame.lua`. Where the cue holds the saved wave nowhere
(a save made in the three seconds before the peace's cue keeps a battle's track), his engine plays the cue's own pick
from its start, as his `ui/tests/sound.lua` checks. The fork's lines were dropped at its sync of 18 December 2026 for his,
which does the same by other names. His was read in the game's window then, through the launcher, without sound, on a
copy of the player's settings, a save made in one start and loaded from the main menu in another: the battle's `Music#2`
at 16.80 s before the save and at 16.82 s two frames after the load; the peace's `Music#6` at 38.84 s and at 38.86 s.
Not kept by either: which cue of a list is next (one cue in each here).

**The screen read again.** The author's too since `0d483ed1`: some 1.5 seconds after the screen shows every kept item
is read again, and one that differs is a line of the log, `FA Remastered: the screen after the load: <item> saved <x>,
now <y>`. This fork's reading, of 17 December 2026, was the same in its fashion (`savedscreen.lua`: `Collect` into a
clean table, each field compared with the save's). That it was not an empty one was seen once: with the chat's pin kept
from being put back, that line was in the log and the check failed on two of its lines.

**What else differs after a load.** Read whole the same day, to the question whether a save gives the game back as it was.
*The simulation:* a game with two AIs, saved at tick 300 and read at tick 900 by a script run in the simulation
(`ExecLuaInSim`, with cheats on), every unit of every army (its army, id, kind, place to a thousandth, health): 31 lines, one
checksum, the same in the game never loaded, in the game loaded over the running one and in the game loaded from a new start
of the program. *The interface's memory:* 917 named values (every module's fields that are numbers, strings or booleans,
the size of each of its tables, the locals of its functions that are such), read twice before the save and after the load.
Four differences were losses then, and none is now: the music's track and place (above); the right view's camera in a split
map (`WorldCamera2`: it came back at the map's middle, as far out as it goes); the game's own camera positions, its keys 1
to 9 (`usercamera.lua`'s `StoredCameraSettings`, in a module a load makes anew); and the reason a recall cannot be asked
for (`diplomacy.lua`), which the simulation tells once at the game's start (`recall.lua`): after a load the diplomacy
dialog's recall button was enabled where the simulation still gated it. This fork kept the four for a day (its requests
12 and 14); the author keeps them since his `25b15876`, in his `savedgame.lua` and his hook of `UserMusic.lua`, and his
`ui/tests/saved_game.lua` checks each. Console variables set in a game hold through a load in the same process.
Differences that are none: modules not imported yet in the new interface; the start values of caches against used ones
(the construction panel's, made anew from the selection); `diplomacy.lua`'s `alliedVictory`, true at the interface's
start and after a load as the simulation has it (`simInit.lua`'s `OnPostLoad` sends it: a player without teammates does
not request it). Left as the author has it
(`docs/ui-saveload.md`: "Lost and not needed"): a sound heard once and a voice line being spoken, and the loop sounds of
units, which start anew (in the first reading of the day: 27 cues playing before the save, 13 looping; 40 after the load,
24 looping). The game's own, untouched: the transmissions' log (`transmissionlog.lua`: `OnPostLoad`), the score's data
(`scoreaccum.lua`: `OnFullSync`) and the build templates, in the profile's preferences.

**The sky after a load** (read on 18 December 2026). The sky is the session's own (`GameSession::Sky`: the hour the game
starts at, a day's length in game seconds, the weather; the lobby's `RemasterDayStart`, `RemasterDayLength`,
`RemasterWeather`). The renderer reckons the hour from the game's tick alone (`render/world_picture.cpp`: the day's start and
the tick over the day's length) and the weather from the game's time (`render/world.cpp`: `WeatherAt`), and a loaded game
reads the day's options from the save's header (`LaunchSaved`): so the sky after a load is what it was at that tick. Read in
the game's window with pictures of the game itself (`moho64ui_ReportPicture('take')`, then `moho64ui_Report`: a zip with
`screenshot.jpg` in it), a session whose day lasts two minutes beside, the camera put in one place. In the original look
(`remaster_look = "original"`, the player's own) the day does not move at all: the pictures at three in the afternoon, at
midnight and after the load were one. In the remastered look, with the weather's effects on (the option
`remaster_weather_effects = 1`, which the presets up to Medium keep off), the afternoon is lit, midnight is dark before
the save and dark after the load from the main menu in a new start of the program, and with rain for the weather it is
falling before the save and after. The engine's line, "the day starts at 9.00 h, a day takes 120 game seconds, weather …",
was the same in the first game and in the loaded one. Not kept, by the renderer's code (`render/world.cpp`:
`World::AdvanceWeather`) and not looked for in the window: what the weather has done to the surfaces by then (the
ground's wetness, snow lying), which the renderer adds up and begins anew.

**A late game** (the same day). Without a window: two AIs of one strength in different teams, their commanders kept from
dying (a script outside the repository, run in the simulation with cheats on), an hour of the game at game speed 10, which
ran a hundred ticks a second to the end. Saved at its fiftieth minute: 231.7 MB in 0.95 s. Read at its sixtieth minute by a
thread of the simulation at that one tick (a script outside the repository too), every unit of every army (its army, id,
kind, place, health): 924 units, one checksum, 385875968, in the game never saved, in the game loaded over the running one
(2.99 s) and in that save loaded from the main menu in a new start of the program (4.24 s). The screen read again after
each load: no difference. Not checked: a game with mods, the remastered sounds where another wave takes the original's
place.

The fork's own check of it was `ui/tests/saved_screen.lua`, after the fashion of `ui/tests/saved_game.lua`, gone since
the fifth sync: `save` set a screen up in a live
game (a selection, a build order chosen, the build mode, the panels, the minimap off, the map split, the chat, the idle
list, the camera where the screen's edge moves it), reads it as nineteen values (the camera's place, zoom, heading and
pitch among them), keeps them in the preferences and quick-saves; `load` loads that save from the main menu with the
screen's edge set to move the view and the mouse never telling the interface where it is; until the interface is shown
the view is asked to be locked and the camera's place (the focus, the zoom, the heading) not to move under the loading
picture, and once the screen is put back the values are compared with the ones before the save and an arrow key is to
move the view at once; `edge` loads it with the pointer telling the interface that it lies at the left edge under the
loading picture, and leaving it as the interface is shown (a full screen's way, without a window: `moho64ui_EdgeScroll`,
`moho64ui_MouseMove`); `hidden` saves with the minimap on and the interface hidden, shows the interface again, loads that
save over the running game and, the interface shown once more, compares the values that a save made so keeps (twelve; the
panels under a hidden interface are not kept). The minimap is read only with the interface shown: put into a save made
under a hidden interface, it came back as off and switched the minimap off after the load, into the profile too (found by a
review of 17 December 2026: `hidden` failed on that line before the mend and passes after); `left` is the player's own way:
a game launched from the skirmish lobby, the screen set up and saved, left for the menu, then loaded through the lobby's
Load button and its dialog's file picker. Its map is whole, as a player's usually is: the other cases split theirs, and the
engine's restore of a split screen makes the views anew, unlocked, so the view the game locked itself is read to stay
locked in `left` alone (with the hook's hold dropped on purpose, it fails on that line).
Every case that loads waits for the screen to be read again and asks for no difference. The game's speed is among the
values only where the session's is adjustable (`GameSpeed = "adjustable"` in the session file). `moho64ui` needs the
variable above in each of these, which are run on a copy of the preferences (`--prefs`; the language `EN`). On 18 December
2026, on the build of the sync with the author's `25b15876`, without a window: each ended `TEST done: 0 failed` — as did
his own `ui/tests/edge_pointer.lua` (12 checks) and `ui/tests/sound.lua`, and the four cases of `ui/tests/saved_game.lua`
run in their order (`save`, `load`, `ingame`, `dialog`), which since his changes ask for the split screen's right view, a
camera spot, the camera positions, the recall's reason and the music with its place — and `--check-lua`: 8,002 files, 0
failed. (At the sync's first running the four cases that load failed each on the view's lock: the engine's restore of a
split screen makes the views anew, unlocked; the hook locks the views it finds since.) Once more that day, on the build of
`a2efacf3d55b` (a note of the sync's review; the commit before it gives `left` its whole map): the five cases, his four,
`edge_pointer` and `sound` again, each 0 failed; and `left` once with the hook's hold dropped on purpose, red on the view's
lock alone. `--check-lua` was not run again then: what had changed since was this check's script and these notes only. In
the game's window, through the launcher, without sound: the menu with the player's own settings, and this check's `load`
and `edge`: each `TEST done: 0 failed`. On the build of the merged `main` (`93868482`, 19 December 2026) the five cases,
his four, `edge_pointer`, `sound` and `--check-lua` once more without a window, each 0 failed; in the window the menu and
this check's `load` and `edge` — and one run of `edge` failed on its arrow's line alone and passed at its repeat. That
run's log could not say why: the line read only "got false, want true". Its cause is not read from the run but taken from
a copy of the check that fails the same way. The engine's rule (`KeyIsDown`): a key is down only while the game's window
is in front; with the window said not to be in front (`moho64ui_WindowFocus(false)`, as a live window tells the engine
when the player goes to another program) the arrow does not move the view. So the check says its window is in front
before the arrow is pressed (`moho64ui_WindowFocus(true)`): it is a check of the view's lock and the screen, not of where
the player is. And the arrow's line names what the engine saw while the key was held. Two controls, copies of the check,
each run as `load` without a window on that build. With the check's line saying `false`: the case fails on that line
alone, with "the key down for the engine false, the view locked false". With the line in place and
`moho64ui_WindowFocus(false)` right before it: the case passes, the line reading "the key down for the engine true". In
the window, through the launcher and without sound, with the check as it is now: `load` and `edge` each ended
`TEST done: 0 failed`, the arrow's line reading "the key down for the engine true". On the build of his `1ce7fb33` merged
into the fork (19 December 2026) all of it once more: the five cases, his four, `edge_pointer`, `sound` and `--check-lua`
without a window, and the menu, `load` and `edge` in the window through the launcher, each 0 failed. The commands:

    moho64ui --init <init.lua> --prefs <a copy> --stage setup --session <a game's configuration> --seed 7 \
             --game-lua ui/tests/saved_screen.lua --frames 200000 --log screen-save.log -- /savecase save
    moho64ui --init <init.lua> --prefs <a copy> --stage frontend --lua ui/tests/saved_screen.lua \
             --game-lua ui/tests/saved_screen.lua --frames 200000 --log screen-load.log -- /savecase load
    moho64ui --init <init.lua> --prefs <a copy> --stage frontend --lua ui/tests/saved_screen.lua \
             --game-lua ui/tests/saved_screen.lua --frames 200000 --log screen-edge.log -- /savecase edge
    moho64ui --init <init.lua> --prefs <a copy> --stage setup --session <a game's configuration> --seed 8 \
             --game-lua ui/tests/saved_screen.lua --frames 200000 --log screen-hidden.log -- /savecase hidden
    moho64ui --init <init.lua> --prefs <a copy> --stage setup --size 1920x1080 --lua ui/tests/saved_screen.lua --lua-again \
             --game-lua ui/tests/saved_screen.lua --frames 400000 --seed 9 --log screen-left.log -- /savecase left

**The checks on the build of the fifth sync** (his `7d6764e3` merged into the fork, 19 December 2026), on a Mac, without a
window and without sound, each `TEST done: 0 failed`: his `ui/tests/saved_game.lua` (`save`, `load`, `ingame`, `dialog`
and `blocked`: the screen among what it asks for now), his `ui/tests/load_edge.lua` (`save`, `left`, the control `middle`,
and the same with the screen split), his `ui/tests/edge_pointer.lua` (12 checks) and `ui/tests/sound.lua` (58), and
`--check-lua` (8,002 files). In the game's window, through the launcher: the menu, `closed in order`; his `load`: 0 failed,
the world loaded in 2.45 s; his `left`: the camera stays under the cover, and one line red, as told above; and a game
with a control group and the minimap shown, saved and loaded over itself, went on from its 20th to its 60th second
(below, the minimap's frame). The commands of his check of the edge (his saved game check's are above, under saving):

    moho64ui --init <init.lua> --prefs <a copy> --stage setup --session <a game's configuration> --seed 7 \
             --game-lua ui/tests/load_edge.lua --frames 400000 --log edge-save.log -- /edgecase save
    moho64ui --init <init.lua> --prefs <a copy> --stage frontend --lua ui/tests/load_edge.lua \
             --game-lua ui/tests/load_edge.lua --frames 400000 --log edge-left.log -- /edgecase left

The same day, before the check was in the tree and before the minimap's mend, the screen was compared in the game's window
by a script outside the repository, over a running game and from the main menu: none different. Not checked: several kinds
of units selected with a factory among them (the check's game has a commander alone), so the build view's tabs (T1 to T4,
the templates) and the scroll were put back only as they already were; and the objectives panel, which that game has none of.

### The minimap's frame

`render/world_picture.cpp`, `DrawMinimap`: the author's own since 19 December 2026 (`b3095c58`, the idea of this fork's
request to him, the parent's 23). With any unit in a control group, the main view asks the picture for the life bars'
anchors while the interface is drawn (it writes the unit's sets under its bars), which begins the frame the host's drawing
was to draw; the minimap's own frame, wanted in the same pass whenever its ground is drawn anew, found the device in that
frame and began a second one. On the Vulkan device that second frame waits for a fence nothing signals: the game stands
still (in the author's reading Direct3D 12 faulted in the driver). Seen here as the load of a save that has a control
group, with the minimap shown. Read on 19 December 2026 in the game's window: on his `1ce7fb33` without the mend no frame
came after the load; with it the loaded game goes on. His lines end the frame that was begun, unseen, as the nine of this
fork did for two days (gone since the fifth sync). The scenario, a script outside the repository: a game with a control
group and the minimap shown, saved, loaded over itself, then 40 game seconds. On the build of the fifth sync, in the
window: the loaded game's screen shown at 20.3 s of the game, the game on to its 60.7 s, `closed in order`.

## The picture by Metal

From 21 December 2026 the program has a native Metal backend on a Mac, beside Vulkan through MoltenVK. It is not this
fork's writing: it is H1D's (Artem Sushchev), from his pull request 21 to the parent (the branch `macos-metal-port`, head
`269d3407`, open there and in conflict with his main when this was written), taken as this fork takes the parent's
requests: the content in one commit of this fork, his commits not in its history. The parent's main has no Metal yet.

**What was taken.** Commits 2 to 5 of that request: the backend `render/gfx_metal.mm` (2,408 lines, the usual Metal API;
the shaders as MSL 3.1, made from the HLSL by DXC and SPIRV-Cross), its changes to the renderer (the shared shaders of
water, ocean, decals and air, the choice of the backend in `render/gfx.cpp`, `WorldPicture`'s Metal path, the window's
`CAMetalLayer` handed over in `ui/app/game_session.cpp`) and the rules of `ui/build_ui.py`. Applied to this fork's main
with three-way merging, 29 files took them without a conflict. (The sixth sync, below, took three of the request's
changes to the shaders out again.) With those rules the Mac build takes
`render/load_test.cpp`, `recover_test.cpp` and `views_test.cpp` out as well (`ui/build_ui.py`'s `win_only`): they are
the Windows viewer's check entry points, and on `main` they only ever compiled on a Mac as `_WIN32`-guarded stubs.

**What stayed ours.** The first commit of that request (saves, Retina, sockets, an .app bundle) was not taken: the fork
and the parent have their own, and saving on a Mac is as written above. In `ui/app/window_sdl.cpp` only Metal's lines
were added to our version: the window is made with `SDL_WINDOW_METAL` when Metal draws, an `SDL_MetalView` is made on it,
and `Window::UsingMetal()` says which backend is in use. The request's changes to Retina, to several displays, to
`MOHO64UI_DISPLAY` and `MOHO64UI_NO_FOCUS` were left out.

**What was mended.** The backend was written against a renderer of 46 texture registers, with the places of the two
shader buffers and the six samplers written as numbers (62, 63 and 64 to 69). The parent's main has 48 registers since
his snow bake (`render/gfx.h`: `kVulkanBufferBinding`, `kVulkanSamplerBinding`), so on this main every shader that reads
a shader buffer failed to compile as MSL, and Metal drew the sky alone: 24 draw calls where Vulkan made 134. The errors
go to the standard error, not to the log. The numbers are the constants of `render/gfx.h` now, and the key of the shader
cache was raised, for the MSL has the places in it.

**How it is chosen.** In Options, the Remastered tab, Graphics API: on a Mac the list names **Metal** and **Vulkan**, and
Metal is the default. The Windows default kept in a profile counts as Metal: the key of Metal in the profile is the
Windows default's, `d3d12`, and nothing of a profile is changed. The list is made by lines added at the end of
`ui/data/hook/lua/options/options.lua`, from the window's word for the platform (`moho64ui_Platform`,
`ui/app/window_sdl.cpp`). A check picks Vulkan with the environment variable `MOHO64_BACKEND=vulkan`, whatever the
option says.

**Where the shaders are kept.** By default in `~/Library/Caches/FA Remastered/shaders` (the request's place, the
system's), not in `~/.cache/fa-remaster-shaders` as the build without Metal had. A check names its own:
`--shader-cache <folder>`.

**Read on 21 December 2026** on MacBook Pro 14-inch, Apple M5 chip (10-core CPU: 4 performance and 6 efficiency cores,
10-core GPU), 24 GB, macOS 27.0.1 (SDK 27.3; `system_profiler` says `Metal Support: Metal 4`), on both backends, each
`TEST done: 0 failed`:

- In a window, silent, every run ended by its own timer: the menu, 300 frames (the log says `the picture's device: Metal
  on Apple M5`, and `Vulkan on Apple M5` with the variable above); a game by the AI Commander mod's check; the game's own
  photo of the world (`remaster_photo`), alike on both by eye; with Metal's validation layer on for a whole game, no
  error. The count of the draw calls in the same scene: 137 on Metal, 134 on Vulkan.
- Without a window: `font_fallback.lua` (7 checks), `lobby_slots.lua` (110), `saved_game.lua` (`save` 12, `ingame` 31,
  `load` 31, `dialog` 39, `blocked` 5), the AI Commander mod's eight runs (116); `moho64 --check-lua`: 8,002 files,
  0 failed.

A run that saves is to let the program start itself again, as it does (`MOHO64_MACOS_ONCE_MORE` not set beforehand):
with the variable set the process stands shifted and saving is refused, as above.

## The sixth sync, 21 to 22 December 2026

The parent's main at `08f3c3e2`: 129 commits since his `7d6764e3`, the last tip this fork had taken. A port to Linux
(thread placement, a build, the sounds, reports, saves at a fixed address); the simulation's memory made smaller
(`70169ff6`: a Lua value takes 8 bytes instead of 16, a table's entry 20 instead of 32, and a saved game is a copy of
that memory); "Big Groups: set off together", the default of new games; a unit kind's files read side by side; movies
read as they play; light groups and the ground's layer cut on by default; the smoke's edge fade; and his answer to
this fork's issue 27, the Graphics API row offering Vulkan alone where there is no Direct3D 12.

**How it was merged.** In a working tree of its own, `git merge` of his tip into this main (the merge base is his
`7d6764e3`, the fifth sync having gone into `main` as a merge commit): five files conflicted, all five files that the
Metal request had changed — `render/air.cpp`, `render/lighting.h`, `render/terrain.cpp`, `src/core/placement.cpp`,
`ui/build_ui.py` — against his light groups in the shaders, his thread placement on Linux and his Linux build. Each was
taken as he has it, and this fork's changes were put back on it: his file whole, and of the request's changes those
that change nothing on Windows and Linux.

- `src/core/placement.cpp`: his structure (the simulation's thread asked for and released, on Windows and on Linux)
  with the request's Apple branches beside it: the threads of the simulation put on Apple Silicon's fast cores by
  their quality of service. A Mac has no core masks, and his check of the mask would keep a Mac from ever pinning, so
  on Apple that check alone is let past.
- `ui/build_ui.py`: his build for Linux and this fork's for a Mac (Apple clang, the Metal backend, SPIRV-Cross) side by
  side. The three test files that a Mac leaves out are left out on a Mac alone now; on Linux he builds them.
- `render/air.cpp`: the request's reordering of the gathering of the air's light, with his night fog inside it.
- `render/lighting.h` and `render/terrain.cpp`: of the request's changes only what is inert elsewhere — the flag of
  the ray queries, an early return, a `[branch]`. Left out: the request's other hash of the sun's shadow (other
  rotations on every system), the hoist of `SmallLightsTraced`'s picks' offset into the choosing branch (his light
  groups rewrote that branch's body; the hoist only saved a few operations a pixel, the picture the same), and in the
  glowing stratum and the wet band of the shore its threshold, its reordering and its limit (other values than his,
  where his layer cut now does the same his way).

The proof that nothing of his was lost and nothing of this fork's stayed stale: the merged tree against his tip
differs in the same 44 files in which this main had differed from his last tip, and outside those five by the same
counts of lines.

**The Graphics API row on a Mac after his change.** His answer to issue 27 has a system without Direct3D 12 offer
Vulkan alone, greyed. On a Mac Metal draws in its place, so this fork makes an exception by lines added to his: on
Apple `HasDirect3D12()` answers true (`ui/maui/worldview.cpp`), so the row keeps two choices and the settings file
carries them — Metal, the default (a kept `d3d12` counts as it), and Vulkan; the texts are this fork's block at the
end of `ui/data/hook/lua/options/options.lua`, as before. His check `ui/tests/graphics_api.lua` has the Mac's
expectations added beside his own and passes here on both backends (31 checks).

**Read on 22 December 2026** on the build of the merge, the same Mac as above, on both backends, each run
`TEST done: 0 failed`:

- Both parts built: 129 objects of the simulation, 330 of the program.
- Without a window: `--check-lua` (8,002 files); this fork's suite as it stands (its `game-save`, `game-load`,
  `game-ingame` and `game-dialog` cases: 12, 31, 31 and 39 — its `screen-*` cases went with the fifth sync);
  `lobby_slots.lua` (110); `saved_game.lua` (`save` 12, `load` 31, `ingame` 31, `dialog` 39, `blocked` 5); his
  `graphics_api.lua` (31); the AI Commander mod's eight runs (116). No script error in any log but the known pair of
  `dialog`.
- A quick save written by a run on one backend was loaded by a run on the other (31 checks): a save does not depend on
  the backend. Seen on the way: the same save loaded under another copy of the preferences passes its "the save loads"
  and fails the checks of the screen (the camera, the groups, the panels stay as at a start), so two runs that save and
  load are to use one copy.
- In a window, silent, ended by their timers: the menu on both backends, `closed in order`; the game's own photo of the
  world alike on both; with Metal's validation layer on for a game, no error.

**The edge of the screen in the window, read on this build (22 December 2026).** His `load_edge.lua`, the `left`
case, silent, in the window: the line the fifth sync's notes have red in a window — `the views take input once the
world shows, not before` — is green here: the views took input at 1.58 s, the cover began to fade at 1.50 s, inside
his bound of 0.1 s, as on `main` after the fifth sync. The edge-scroll line of the same case read false twice (the
camera stood still for its 30 frames) and green in the two window runs of the merge's own build, the camera moving
156.25 units in the second of them — the program of these runs the same but for the stamp of the notes' commit. A
probe run of a copy of the case, made to settle the cause, showed the edge working the moment the real pointer
stood at the edge: the camera slid 659 units to the left edge once the views were unlocked, after the cover began
to fade, the save's camera having held to that fade. The code says what the line follows in a window: a live
window tells a loaded interface where the real pointer stands before the case names its synthetic place
(`ui/app/run_window.cpp` 582–589), and once told, a second telling is refused (`ui/maui/input.cpp` 314); so the
case's pointer at the left edge is refused and the line follows the real pointer. It belongs to where the pointer
of whoever is at the Mac rests, not to the build.

Not checked at this sync: the builds of Windows and Linux (the build script's Linux lines are his, with this fork's
Mac lines beside them, and were not run here); a map with snow on Metal; the world by eye in a window.

## Cmd for Ctrl on a Mac: the names of keys (22 December 2026)

On a Mac the game's Ctrl is Cmd (`ui/app/window_sdl.cpp`, `kCmdIsCtrl`): both keys work, and until now the player read
"Ctrl" wherever a key was named (the fork's issue 26). The word changes in one place, the hook
`ui/data/hook/lua/keymap/properkeynames.lua`, read after the game's table of the names the screen shows
(`/lua/keymap/properkeynames.lua`): on a Mac, and only there (`moho64ui_Platform` is `macos`), the shown name of Ctrl is
**Cmd**. The sign ⌘ was not taken: it is not known that the game's faces have it, and no window was looked at.

- What reads that name, in the game's code: the key binding screen (its list, and the text while the player hits the
  keys), its tooltips, the key's name inside its translated lines; and in this program's: the command palette, Report a
  Problem's line, the re-test panel's hint.
- What does not change: the keys. The binding the key binding screen stores is made of `keyNames.lua`'s words, the saved
  bindings and the engine's matching go by `Ctrl-...`. Windows and Linux read what they read.
- Still says Ctrl, in lines written as plain text: the unit inspector ("Ctrl-Alt-I closes"), the replay timeline's
  tooltip, the What's New list; and the AI Commander mod's line, in its own repository.

The check is `ui/tests/key_name_mac.lua` (11 checks, the front end, without a window). On the installed build of
`4b5fb6e1`, with this tree's `ui/data` by `--own`: 0 failed; on the installed tree, without the hook, the same script
fails 7 lines, those that expect Cmd. `report_ask.lua` in the front end (16 checks) and `retest.lua`'s `panel` case each
keep the author's line and have the Mac's beside it; both ended 0 failed. Without a window the key binding screen had
drawn one text of a key when the check read it; every row of its list is made by `FormatKeyName`, which the check calls.
No reader of that table goes by its values: in the game's data (FAF 3840, searched on 22 December 2026)
`ui/dialogs/keybindings.lua` and `keymap/keymapper.lua`'s `LocalizeKeyName`, in this program `palette.lua`, `report.lua`
and `retest.lua`; the AI Commander mod does not read it. The stock game's own archives and other mods were not searched.
Not checked: a picture of these screens in a
window; the builds of Windows and Linux; Cmd pressed in these runs (that the engine takes it as Ctrl is
`ui/tests/sdl_input.lua`'s, not run here).

## The sun's far shadow cascades kept on a Mac

22 and 23 December 2026, issue 31. Measured on a MacBook Pro 14-inch with an Apple M5 chip (10-core CPU: 4 performance
and 6 efficiency cores, 10-core GPU), 24 GB, macOS 27.0.1, by Metal, the Remastered look, MSAA 4, 1512x949, a recorded
skirmish on Seton's Clutch replayed in a window: a frame on the pause costs the card 6.6-7.0 ms, and the sun's shadows
about 1.8 ms of it across their three cascades (4096 at Shadow Quality High). His `[cardcost]` keep of the far cascades
(`World::shadowKeep`, `render/shadows.h`'s `keepEvery`; the viewer's `--shadow-keep <n>`) was built and off in the game:
`World::shadowKeep` stood at 0.

This fork starts a Mac at 2: the lines added at the top of `World::World` (`render/world.cpp`, under `__APPLE__`). The
nearest cascade is drawn every frame as before; each farther one is drawn anew every second frame, in turn, and kept in
between while it still serves (the sun unmoved and the cascade still covering what the nearer one sees), the map drawn
again the moment either stops holding (his own checks in `Shadows::Place`). A unit moving far off casts its shadow where it
stood a frame before, as his comment at the field says. What is set after construction keeps its way: the viewer's
`--shadow-keep 0` draws every cascade every frame again. Windows and Linux start at 0 as before.

Measured by the fork's builds in turn with the installed build of the fork's `main` (three runs each on 22 December; the
card's ms a frame on the pause, the least of a run's seconds): 6.64-6.69 against 6.40-6.45, 5 %. Together with the change
of the next section, three and more runs on 23 December: the frame 0.6-0.8 ms shorter, 9-11 %. Not checked: a heavy battle
(the replay has none); shadows by eye in play on other maps.

## The picture's copies resolved where the pass stores, by Metal

22 and 23 December 2026, issue 31. A copy of the picture (the water's and a cloaked unit's look through to what is behind
them, `Post::CopyBehind`; the last pass into the picture the screen reads, `Post::Present`) is a multi-sample picture
averaged into an ordinary one. In Metal each was a pass of its own after the pass that drew: it loaded the multi-sample
picture from memory, averaged it and stored the multi-sample picture again. Three of them a frame at the usual settings.

Now the pass that drew makes the copy where it stores (`PassDesc::resolve`, `Device::StoreResolve`; the lines marked
`[storeresolve]` in `render/gfx.h`, `post.cpp`, `bg_load.h` and `gfx_metal.mm`): the samples leave the card's tiles
averaged, none loaded again. The pass is known one frame ahead only, for a copy is asked for after the pass that drew; so
`Post` remembers after which scene pass of a frame each copy was asked, and the frame after gives that pass its resolve at
its store. Nothing depends on the remembering: `MetalDevice::Resolve` finds its work done only when the multi-sample
picture was really resolved into that very target at the store of the last pass that drew into it (passes into other
targets in between leave it so), a pass that draws into the multi-sample picture again makes that copy stale, and a frame
that asks elsewhere gets the pass of its own, as before. A pass that is paused and resumed in its middle (an upload, a
mark) resolves at the end of each of its encoders: the same picture written once more, nothing else. Direct3D 12 and
Vulkan do not change: `StoreResolve` is false there and `Post` asks nothing.

Measured on 22 December 2026, three runs in turn with the installed build (the least of a run's seconds, the card's ms a
frame on the pause): 6.62-6.87 against 6.30-6.34, 5 %. The pictures are the same: the replay's fingerprint check, and
photos of one tick against the build without the change. `MOHO64_METAL_NO_STORE_RESOLVE` in the environment makes the
copies in passes of their own again. Not checked: a photo of several tiles and two views at once by eye.

## Not working, or not checked

- **The world was white in a game** in the build of the parent's `main` at `45d29fda`, with the original look and the
  lens on: the parent mended that on 13 December 2026 (`cb5a34b1`: the bloom read another picture's alpha), after
  this fork's last sync; the sync of 16 December 2026 brought the mend in, and the land is drawn since.
- **The menu is on dusk, a black ground**: his film is the default background since `70ea6a3d`, and its files
  (`films/menu_<height>.mp4` and `.jpg` beside the program) are not released; its flight would go over
  `/maps/SETONS_R/SETONS_R.scmap`, which is not among the installed maps either. That map is the author's own remake of
  Seton's Clutch, not released when this was written: it is to come with the first release as the pack "Maps SETONS_R"
  (`ui/tools/package.py`), so there is nowhere to take it from yet. The log says "the menu's background: film -> dusk" and
  warns of the map.
- **A replay** has not been played on a Mac, so whether the ARM build is the Windows build's beat for beat is not
  known; the project showed it for x86-64 only.
- **Cyrillic in the decorative faces** was checked on the main menu only, not on the other screens.
- **The screen after a load** is his (above): he keeps not the build mode and three parts more that the fork's kept, and
  his test tries neither a save made with the interface hidden nor an open list of idle units, as his `docs/ui-saveload.md`
  says itself (the test's army has no idle unit). This fork's check looked at both, its `hidden` case at the first and its
  `save` and `load` at the second; it went with the fifth sync.
- **The picture under his texture streaming** was not looked at. It came in with the sync of 19 December 2026 (his
  `2e30ea45`: on by default in a game — a unit's texture larger than 512 is made at a smaller size first, at its full size
  once it is drawn large; `remaster_texture_streaming 0` turns it off) and here goes over MoltenVK. In that day's runs it
  was on and went on: `load` and `edge` in the window ended with "29 small at the end, 0 full", and the loaded game with a
  control group swapped 3 textures up. Whether a swap is seen on the screen is not known.
- **A game to its end**: the checks saw one to its 40th second.
- **Metal** ("The picture by Metal", above): a map with snow was not played on it, so the snow bake's pass and its two
  texture registers, the cause of the mending, were not exercised; the builds of Windows and Linux were not made with
  the request's changes to the shared renderer; the world was seen through the program's own photos and the count of its
  draw calls, not by eye in a window; ray tracing on Metal (the backend has it: the log says `ray tracing: yes`) was not
  tried; and Metal 4, the family of the API that the system names, is not used: the backend is the usual Metal API.
- **A save made before a restart of the Mac** has not been loaded. The audit, the saved games' safety net
  (`MOHO64_SAVE_AUDIT`, `docs/save-load.md`), is built on Windows only, so the block has not been read through on a
  Mac. And on a Mac the C++ library is the system's own, outside the program, where no start puts it: a pointer of a
  saved game into it may be another's after a restart. What was looked at (`bps_.fileExists`, `DeferAction`) holds
  lambdas, whose tables are in the program.
