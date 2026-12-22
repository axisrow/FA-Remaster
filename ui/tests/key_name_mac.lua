-- The name of Ctrl where the player reads it (the fork's issue 26; ui/data/hook/lua/keymap/properkeynames.lua): on a
-- Mac the game's Ctrl is Cmd (ui/app/window_sdl.cpp, kCmdIsCtrl), and the screen says so wherever a key is named as
-- the game names it: the key binding screen's list, the command palette, Report a Problem. The keys do what they did:
-- the map's spelling is Ctrl-... and the engine answers by it (that Cmd is taken as Ctrl is the engine's own, checked
-- by ui/tests/sdl_input.lua; no line of it is touched). Elsewhere than a Mac nothing changes, and the same lines
-- expect the game's own word.
-- In the front end, on a copy of a preferences file whose language is EN:
--   moho64ui --init <init.lua> --prefs <a copy> --stage frontend --no-world --size 1920x1080
--            --lua ui/tests/key_name_mac.lua --frames 300 --log out.log
-- Every check logs "TEST ok ..." or "TEST FAIL ..."; the last line is "TEST done: <n> failed".
local failed = 0
local function check(what, got, want)
    if got == want then
        LOG("TEST ok   " .. what)
    else
        failed = failed + 1
        LOG("TEST FAIL " .. what .. ": got " .. tostring(got) .. ", want " .. tostring(want))
    end
end

local mac = rawget(_G, 'moho64ui_Platform') == 'macos'
local ctrl = mac and "Cmd" or "Ctrl"
local names = import("/lua/keymap/properkeynames.lua").properKeyNames
local keyNames = import("/lua/keymap/keynames.lua").keyNames
local Dialog = import("/lua/ui/dialogs/keybindings.lua")

check("the name the screen reads for Ctrl", LOC(names.Ctrl), ctrl)
check("as the key binding screen writes while a key is hit", LOC(names[keyNames['11']]) .. "-", ctrl .. "-")
check("a binding with Ctrl, as the key binding screen lists it", Dialog.FormatKeyName("Ctrl-Shift-P"), ctrl .. " + Shift + P")
check("a binding without Ctrl is as it was", Dialog.FormatKeyName("Alt-F9"), "Alt + F9")
check("Report a Problem's key", import("/moho64ui/lua/report.lua").KeyText(), ctrl .. " + F1")

-- the keys do what they did: the map's words are as they were, and the engine answers by them
check("the map's word for Ctrl is as it was", keyNames['11'], "Ctrl")
check("Ctrl-Shift-P is still the palette's key", moho64ui_KeyMapAction("Ctrl-Shift-P"), "remaster_palette")

ForkThread(function()
    WaitSeconds(1)
    check("the main menu's line names the key", import("/lua/ui/menus/main.lua").RemasterMenuReport.text,
        "Report a Problem  (" .. ctrl .. " + F1)")
    local Palette = import("/moho64ui/lua/palette.lua")
    moho64ui_Key("p", "Ctrl Shift")
    check("Ctrl-Shift-P opens the palette", tostring(Palette.State.open), "true")
    local shown
    for _, e in Palette.State.entries do
        if e.id == 'action:remaster_report_ask' then shown = e.keyText end
    end
    check("the palette's rows name the key as the screen does", shown, ctrl .. " + F1")
    moho64ui_Key("p", "Ctrl Shift")
    -- the key binding screen itself: every text its list has drawn
    Dialog.CreateUI()
    WaitFrames(3)
    local mine, other, drawn = 0, 0, 0
    GetFrame(0):ApplyFunction(function(control)
        local ok, text = pcall(control.GetText, control)
        if ok and type(text) == 'string' and string.find(text, " + ", 1, true) then
            drawn = drawn + 1
            if string.find(text, ctrl .. " + ", 1, true) then mine = mine + 1 end
            if string.find(text, (mac and "Ctrl" or "Cmd") .. " + ", 1, true) then other = other + 1 end
        end
    end)
    check("the key binding screen's list names Ctrl as " .. ctrl .. " in every row drawn", mine > 0 and other == 0, true)
    LOG("TEST note the key binding screen: " .. drawn .. " texts of keys drawn, " .. mine .. " with '" .. ctrl .. " + ', " .. other .. " with the other word")
    Dialog.CloseUI()
    LOG("TEST done: " .. failed .. " failed")
end)
