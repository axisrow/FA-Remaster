# FA Remastered on a Mac: this fork's notes

From the fork (axisrow/FA-Remaster), 11 to 13 December 2026. The parent's README keeps its own text; what was
built and run on a Mac is written here, in a file of this fork's own, so that a merge of the parent's changes
meets no conflict. The four changes that make the program build and run on a Mac are in the parent's `main` since
11 December 2026, as the maintainer committed them ([pull request 17](https://github.com/invictus-1/FA-Remaster/pull/17)):
`std::numeric_limits` in place of `FLT_MAX` and `FLT_EPSILON` in two files of the renderer; the `-mcpu=x86_64_v2`
flag only where the target is x86-64; operator new and delete not replaced on Apple; and a character a face has
not taken from the game's Arial. This fork has them as he wrote them, and differs from the parent in this file,
the launcher and one line of the README.

## What ran on a Mac

The machine: Apple Silicon (an M5 Pro), macOS 27.0.1; the game's files are FAF's game data, version 3840.

- The simulation (`moho64`), built and run on the Mac on 11 December 2026, read the game's files and compiled
  every script of them (`--check-lua`: 8,002, none failed). It has not played a replay there, and whether it is the
  Windows build's beat for beat is not known.
- The renderer's Vulkan backend first ran on a Mac on 11 December 2026, in the game's window, through MoltenVK.
- The game with its interface (`moho64ui`) ran on 11 December 2026: its window opened and drew the main menu,
  and its font test (`ui/tests/font_fallback.lua`) passed; the map behind the menu was loaded (the log counts its
  5,182 objects). A game has been played on it since, with sound and in Russian (the parent's README gives the
  report). Saving a game does not work on a Mac yet.

## Building on a Mac

CMake and pkg-config are not on that Mac, so the repository's own scripts are used. They need Python and Zig:

    python3 -m venv /tmp/fa-venv
    /tmp/fa-venv/bin/pip install ziglang
    /tmp/fa-venv/bin/python tools/build_zig.py --out build-zig-arm
    /tmp/fa-venv/bin/python ui/build_ui.py --sdl-lib /opt/homebrew/opt/sdl3/lib --out build-ui-arm

`ziglang` 0.17.1 was used (the parent's README names 0.16.0 for its Linux line). `--sdl-lib` says where Homebrew's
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
  the menu in Russian, the log saying `Vulkan on Apple M5` and ending with `closed in order`.

The same day, over the tree of the parent's `main` at `45d29fda` merged into the fork, both builds were made
again: `moho64` 126 of 126 objects, `moho64ui` 308 of 308.

## Not working, or not checked

- **Saving a game** does not work on a Mac: without the replaced new and delete the simulation's objects do not
  go into the game's own block of memory, and a game started there logs "the game's block of memory is taken: this
  game cannot be saved". The parent's maintainer will see to it in a port of his own; until then the Esc menu says
  "Saving a game does not work on a Mac yet."
- **The menu is on a black ground**: since the parent's newer commits its flight goes over
  `/maps/SETONS_R/SETONS_R.scmap`, which is not among the installed maps (the log's warning says so).
- **A replay** has not been played on a Mac, so whether the ARM build is the Windows build's beat for beat is not
  known; the project showed it for x86-64 only.
- **Cyrillic in the decorative faces** was checked on the main menu only, not on the other screens.
- **The save message** was read in the code. No game is started by a script on a Mac: the parent's test of it
  needs a session file that is not in the repository.
