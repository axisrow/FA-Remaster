# FA Remastered on a Mac: this fork's notes

From the fork (axisrow/FA-Remaster), 11 to 13 December 2026. The parent's README keeps its own text; what was
built and run on a Mac is written here, in a file of this fork's own, so that a merge of the parent's changes
meets no conflict. The four changes that make the program build and run on a Mac are in the parent's `main` since
11 December 2026, as the maintainer committed them ([pull request 17](https://github.com/invictus-1/FA-Remaster/pull/17)):
`std::numeric_limits` in place of `FLT_MAX` and `FLT_EPSILON` in two files of the renderer; the `-mcpu=x86_64_v2`
flag only where the target is x86-64; operator new and delete not replaced on Apple; and a character a face has
not taken from the game's Arial. This fork has them as he wrote them, and differs from the parent in this file,
the launcher, one line of the README, the lines that make a saved game work on a Mac (below), the lines that bring
the screen back after a load (below), the lines by which the view moves for no pointer it was not told of (below), and
the lines by which a sound is asked for one wave at one place (below).

## What ran on a Mac

The machine: Apple Silicon (an M5 Pro), macOS 27.0.1; the game's files are FAF's game data, version 3840.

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
(`--target x86_64-macos --out build-zig-x64`), and that program starts.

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
again: `moho64` 126 of 126 objects, `moho64ui` 308 of 308 (128 and 310 with the two files of this fork below).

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

On 16 December 2026 the five cases of that test passed on an M5 Pro: `save` (33.9 MB, half a second), `load`,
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

The engine's saved game keeps the camera and the control groups and leaves the rest of the screen (`docs/ui-saveload.md`:
"Lost and not needed: the current selection, as in the original"). This fork keeps the screen too. `ui/data/lua/savedscreen.lua`
is this fork's own file; the engine's `ui/data/lua/savedgame.lua` has two lines added, each calling it inside a `pcall`, so
that neither a save nor a load can be broken by it.

What comes back after a load: the units selected; the command mode with its data (a build order chosen, and the like) and
the build mode; the construction panel's view (the build view, the attached units or the enhancements), its tab and its
scroll; every panel as it was, collapsed or shown (the menu bar, the multi-function panel, the economy panel, the score
panel, the avatars, the control groups, the objectives); the minimap; the idle list that was open; the split map with its
right view's camera; the game's own camera positions (its keys 1 to 9); the reason a recall cannot be asked for; the
reclaim labels; the interface hidden; the game's speed; the chat window with its recipient, its pin and its log; and the
music, the battle's or the peace's, with the track that played and the place in it.

What does not come back: the Esc menu and the dialogs opened from it (a game saved from the menu is to go on after the
load); what belongs to the pointer (the unit card under it, the ghost of a building being placed); the objectives' and the
transmissions' logs; the sounds that were playing, a cue heard once or a voice line; and, with
the interface hidden at the save, which of the panels under it were collapsed (the game
keeps no such state then either). The minimap is not put into such a save either: under a hidden interface its window is
taken in and its state reads as off whatever the player chose; the preference `stratview` holds it, and the loaded game
makes the minimap by it.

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

- *A pointer the interface was not told of moves nothing* — the engine's rule, in lines of this fork added to the parent's
  files and marked `[mousereported]`, none taken away: `ui/maui/control.h` has `UiManager::mouseReported`, false until
  `MouseMove` or `MouseButton` (`ui/maui/input.cpp`) tells the interface of the pointer, and `AdvanceCamera`
  (`ui/maui/worldview.cpp`) takes back what the screen's edge added while that is so. The flag `edgeScroll` is the window's
  own and is not touched.
- *A loaded game answers no input until its interface is shown* — the game's own lock, kept. The game locks the view as it
  makes the screen (`gamemain.lua`: `CreateUI`; `worldview.lua`'s `LockInput` stops every input, the keys with the pointer,
  and hides the cursor) and unlocks it at its first frame (`OnFirstUpdate`), 3.5 seconds before anything can be seen.
  `ui/data/hook/lua/ui/game/worldview.lua`, a hook of this fork, keeps that unlocking for a game whose screen is restored:
  `savedscreen.lua` asks for it (`RemasterKeepLockedUntilShown`) and ends it as the interface is shown
  (`RemasterUnlockInputNow`), when what the game asked for meanwhile is answered and nothing it did not ask for. So a
  pointer lying at an edge under the loading picture, told of or not, moves nothing there; from the showing on the keys
  and the clicks work at once.

(For some hours that day the first mend did otherwise: the views stayed locked after the showing too, until the mouse
moved, and the arrow keys were not answered; and the camera was put back once more at the showing. Both are gone.) A new
game is not touched: its camera starts over the map's middle as far out as it goes, where the edge cannot move it.

**The music** is kept: the battle's or the peace's, the track that played and the place in it. FAF's `UserMusic.lua` keeps
which in its own locals, which a load makes anew; the first frame of any game starts the peace (`gamemain.lua`:
`OnFirstUpdate`), so a battle saved came back with the peace's cue. And neither of its two cues is one track: `Battle` holds
four and `Base_Building` five, of which the engine takes one at random at every play (`SoundSystem::PlayCue`), so a load,
which starts the music anew, played another track of the right mode, from its beginning. `ui/data/hook/lua/UserMusic.lua`,
a hook of this fork, is read after the game's file and sees its locals. `RemasterSavedMusic` gives the tick the battle began
(or 0), the tick of the battle's last notice, the notices counted, and the wave the music plays with the place in it;
`RemasterRestoreMusic` takes them, first in the restore, before the game's first frame. The loaded game's first music plays
what was saved: the game's own function plays its cue, and for that one play "Wave" and "At" stand in the cue's table, so
the engine plays the saved wave from the saved place. A battle saved, its watch goes on over the ticks the save has, the
peace coming 200 ticks after the last notice as before; the peace saved, the peace, the notices counted as they were.
Where no track played at the save nothing is asked. And where the cue holds the saved wave nowhere, the engine plays the
cue as any play does, its own pick from its start: a save made in the three seconds before the peace's cue keeps a battle's
track (the game's `PlayMusic` leaves it sounding until then, and `BattleStart` is 0 already), which the peace's cue does not
hold (`Battle` holds `Music#0`, `#2`, `#5` and `#8`, `Base_Building` `#1`, `#3`, `#6`, `#7` and `#9`, as each was asked of
the engine for every wave of the bank); a mod's sounds may be saved with and loaded without.
For that the engine has lines of this fork added to the parent's files, marked `[soundwave]`, none taken away. A sound's
table may carry "Wave" (a wave bank's name, `#` and the wave's number, as `moho64ui_SoundInfo` names it) and "At"
(seconds): `PlaySound` reads them (`ui/user/sound_bindings.cpp`) and asks `SoundSystem::PlayWave`, which has the pick of the
cue's sound and of its event fall on that wave (`ui/sound/sound_system.cpp`); `moho64ui_SoundOf(handle)` gives a playing
sound's wave, place and length, and nothing for what is not a sound's handle; the mixer's `Seek` and `Where` are where a
voice's place is set and read (`ui/sound/mixer.cpp`), and a place that is not a finite number is not set: the wave begins
at its start. Not kept: which cue of a list is next (one cue in each here).
In the game's window, through the launcher, without sound, on the player's own settings: before the save the battle's track
`Music#2` at 13.80 s; after the load from the main menu, read three frames on, `Music#2` at 13.80 s, and at 20.04 s six
seconds later.

**The screen read again.** 1.5 seconds after the screen is put back, `savedscreen.lua` reads it once more (`Collect` into
a clean table) and compares every field with what the save kept, the music left out: its notices are counted as the game
goes, so a save made in a battle and loaded into that battle reads another number seconds on, though the music is as it
was saved (the check below reads it right after the restore). Each difference is a line of the log, `moho64ui: a loaded
game's screen, not as it was saved: screen.chat.pinned: saved true, now nil`, so a player's own log says what did not come
back. That the reading is not an empty one was seen once: with the chat's pin kept from being put back, that line was in
the log and the check below failed on two of its lines.

**What else differs after a load.** Read whole the same day, to the question whether a save gives the game back as it was.
*The simulation:* a game with two AIs, saved at tick 300 and read at tick 900 by a script run in the simulation
(`ExecLuaInSim`, with cheats on), every unit of every army (its army, id, kind, place to a thousandth, health): 31 lines, one
checksum, the same in the game never loaded, in the game loaded over the running one and in the game loaded from a new start
of the program. *The interface's memory:* 917 named values (every module's fields that are numbers, strings or booleans,
the size of each of its tables, the locals of its functions that are such), read twice before the save and after the load.
Four differences were losses, and are kept since: the music's track and place (above); the right view's camera in a split
map (`WorldCamera2`: the engine's `savedgame.lua` keeps `WorldCamera` alone, and it came back at the map's middle, as far
out as it goes); the game's own camera positions, its keys 1 to 9 (`usercamera.lua`'s `StoredCameraSettings`, in a module a
load makes anew); and the reason a recall cannot be asked for (`diplomacy.lua`), which the simulation tells once at the
game's start (`recall.lua`): after a load the diplomacy dialog's recall button was enabled where the simulation still gated
it. Console variables set in a game hold through a load in the same process. Differences that are none: modules not
imported yet in the new interface; the start values of caches against used ones (the construction panel's, made anew from
the selection); `diplomacy.lua`'s `alliedVictory`, true at the interface's start and after a load as the simulation has it
(`simInit.lua`'s `OnPostLoad` sends it: a player without teammates does not request it). Left as the author has it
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

The check is `ui/tests/saved_screen.lua`, after the fashion of `ui/tests/saved_game.lua`: `save` sets a screen up in a live
game (a selection, a build order chosen, the build mode, the panels, the minimap off, the map split with the right view's
camera put elsewhere, the chat, the idle list, the camera where the screen's edge moves it, a camera position of the game's
own, a reason a recall cannot be asked for, the music of a battle), reads it as twenty-three values (the camera's place,
zoom, heading and pitch among them, and the track the music plays), keeps them in the preferences and quick-saves; `load`
loads that save from the main menu with the screen's edge set to move the view and the mouse never telling the interface
where it is, as after a load it has not moved; once the screen is put back the music is read at once, as saved, its track
among it, then five notices come, as of a fight that goes on, before the reading, which is not to call it different, and
the values are compared with the ones before the save; `edge` loads it with the pointer telling the interface that it lies at the left edge under the loading
picture, and leaving it as the interface is shown (a full screen's way, without a window: `moho64ui_EdgeScroll`,
`moho64ui_MouseMove`). In each case that loads the view is asked to be locked until the interface is shown and let
go then, and the camera's place (the focus, the zoom, the heading: a whole view reads the pitch of a split game's
camera as another) not to move under the loading picture — without the game's lock kept, `edge` fails on both
lines; then an arrow key is to move the view at once, and in `load` the peace music is to come back 200 ticks after
the battle's last notice and before 240 (the game's watch looks at its timer once a real second, and in a window the
game's time runs ahead of the real one after a load, so one look is more than ten ticks there: 219 were read in the
game's window on 17 December 2026, where the bound was 215), and `load` ends by asking the engine for one wave of a cue at
one place and reading it back (`Music#5` at 37.5 s, 191.3 s long: without a window nothing is mixed, so the place stays
where it was asked), then for a wave the cue does not hold (`Music#1`, one of the peace's: the battle's cue plays its own
pick, another wave, from its start), for a place that is not a finite number (`Music#5` at 0), and, through the hook
itself, for the first music of a loaded game (`RemasterRestoreMusic`, then `StartPeaceMusic`: `Music#1` at 37.5 s);
`hidden` saves in the peace's music, with the minimap on and the interface hidden, shows
the interface again, loads that save over the running game and, the interface shown once more, compares the values
that a save made so keeps (sixteen; the panels under a hidden interface are not kept). The
minimap is read only with the interface shown: put into a save made under a hidden interface, it came back as off and
switched the minimap off after the load, into the profile too (found by a review of 17 December 2026: `hidden` failed on
that line before the mend and passes after); `left` is the player's own way: a game launched from the skirmish lobby, the
screen set up and saved, left for the menu, then loaded through the lobby's Load button and its dialog's file picker.
Every case that loads waits for the screen to be read again and asks for no difference. The game's speed is among the
values only where the session's is adjustable (`GameSpeed = "adjustable"` in the session file). `moho64ui` needs the
variable above in each of these, which are run on a copy of the preferences (`--prefs`; the language `EN`); on 17 December
2026, without a window, each ended `TEST done: 0 failed` on the build with the engine's lines — and without those lines
`load` failed on its camera's line, the camera 233 units from where it was saved. The same day in the game's window,
through the launcher, on the player's own settings and a save whose camera stood where theirs did (667.3, 18.7, 343.0;
zoom 27.92), the mouse not moved: under the loading picture the view locked and the camera still; the view let go as the
interface was shown, the camera where it was saved for 8 seconds; the left arrow moving it 100 units in half a second; the
screen read again without a difference. The same once more with the pointer telling the interface that it lay at the
screen's edge under the picture and leaving it as the interface was shown. The commands:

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

The same day, before the check was in the tree and before the minimap's mend, the screen was compared in the game's window
by a script outside the repository, over a running game and from the main menu: none different. Not checked: several kinds
of units selected with a factory among them (the check's game has a commander alone), so the build view's tabs (T1 to T4,
the templates) and the scroll were put back only as they already were; and the objectives panel, which that game has none of.

### The minimap's frame

`render/world_picture.cpp`, lines added in `DrawMinimap`: nine lines of this fork in the parent's file. With any unit in a
control group, the main view asks the picture for the life bars' anchors while the interface is drawn (it writes the unit's
sets under its bars), which begins the frame the host's drawing was to draw; the minimap's own frame, wanted in the same
pass whenever its ground is drawn anew, found the device in that frame and began a second one. On the Vulkan device that
second frame waits for a fence nothing signals: the game stands still. Seen as the first drawing of the minimap after the
load of a save that has a control group (four seconds after the screen came); in a game that goes on the same drawing
comes as the hour changes. The frame that was begun is ended unseen first, as `TakePhoto` does. With those lines a game
with a control group and its minimap shown ran on from its 13th to its 53rd second, and the loads above passed.

## Not working, or not checked

- **A pointer the interface was not told of** still reads as the screen's corner to the rest of the engine: the view asked
  what lies under the pointer (`CursorView`, and `GetMouseWorldPos` with it), the cursor information a view gives its
  scripts, and the hovering of a waypoint's line (`ui/maui/worldview.cpp`). None of them moves anything by itself, so they
  are as the author's code has them; only the camera's edge has the rule above.
- **The world was white in a game** in the build of the parent's `main` at `45d29fda`, with the original look and the
  lens on: the parent mended that on 13 December 2026 (`cb5a34b1`: the bloom read another picture's alpha), after
  this fork's last sync; the sync of 16 December 2026 brought the mend in, and the land is drawn since.
- **The menu is on a black ground**: since the parent's newer commits its flight goes over
  `/maps/SETONS_R/SETONS_R.scmap`, which is not among the installed maps (the log's warning says so).
- **A replay** has not been played on a Mac, so whether the ARM build is the Windows build's beat for beat is not
  known; the project showed it for x86-64 only.
- **Cyrillic in the decorative faces** was checked on the main menu only, not on the other screens.
- **A game to its end**: the checks saw one to its 40th second.
- **A save made before a restart of the Mac** has not been loaded. The audit, the saved games' safety net
  (`MOHO64_SAVE_AUDIT`, `docs/save-load.md`), is built on Windows only, so the block has not been read through on a
  Mac. And on a Mac the C++ library is the system's own, outside the program, where no start puts it: a pointer of a
  saved game into it may be another's after a restart. What was looked at (`bps_.fileExists`, `DeferAction`) holds
  lambdas, whose tables are in the program.
