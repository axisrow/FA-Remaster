-- FA Remastered, this fork (22 December 2026; the fork's issue 26): on a Mac the game's Ctrl is Cmd
-- (ui/app/window_sdl.cpp, kCmdIsCtrl). Cmd's key reaches the game as Ctrl's and, held, the events say Ctrl, so every
-- binding spelled Ctrl-... works with either key. Only the word was wrong: the player read "Ctrl" where Apple's key is
-- Cmd. The word changes here and nowhere else: this table is what the screen reads when it names a key (the key binding
-- screen's list and its "hit the key combination" text, the game's tooltips and the key's name inside its translated
-- lines (Localization.lua), and this program's lines that name a key as the game names it: the command palette, Report
-- a Problem, the re-test panel).
-- The keys do what they did. The binding the key binding screen stores is made of keyNames.lua's words (keyPattern),
-- the saved bindings and the engine's matching go by "Ctrl-...", and the keys of this table are as they were: only the
-- name of Ctrl is another. No reader of the table goes by its values: each looks a key up to show its name. In the
-- game's data (FAF 3840, read on 22 December 2026): ui/dialogs/keybindings.lua and keymap/keymapper.lua's
-- LocalizeKeyName; in this program: palette.lua, report.lua, retest.lua. The stock game's own archives and mods were
-- not searched.
-- Windows and Linux read what they read now. moho64ui_SdlCmdIsCtrl comes from kCmdIsCtrl
-- (ui/app/window_sdl.cpp), so this changes the display only where Cmd is the game's Ctrl.
if rawget(_G, 'moho64ui_SdlCmdIsCtrl') then
    properKeyNames['Ctrl'] = "Cmd"
end
