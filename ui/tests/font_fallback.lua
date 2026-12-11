-- A character a face has not is drawn from a stand-in (ui/maui/font.cpp, FaceFor): a Cyrillic caption in one of
-- the game's decorative faces (they have Latin letters only) shows its letters. On Windows GDI's font linking
-- does that; where the font files are drawn by the program itself it is the game's Arial.
-- Checked by width: in such a face two different Cyrillic letters have different advances (a missing letter alone
-- has one width for all, the .notdef glyph's), and the face still sets the Latin letters it has itself.
--   moho64ui --init <init.lua> --prefs <a copy> --stage frontend --size 1920x1080 --lua ui/tests/font_fallback.lua
--            --frames 60 --log out.log
-- Every check logs "TEST ok ..." or "TEST FAIL ..."; the last line is "TEST done: <n> failed".
local UIUtil = import("/lua/ui/uiutil.lua")

local failed = 0
local function check(what, got, want)
    if got == want then
        LOG("TEST ok   " .. what)
    else
        failed = failed + 1
        LOG("TEST FAIL " .. what .. ": got " .. tostring(got) .. ", want " .. tostring(want))
    end
end

ForkThread(function()
    WaitFrames(1)
    local root = GetFrame(0)
    local function width(text, face)
        local t = UIUtil.CreateText(root, text, 22, face)
        local w = t:Width()
        t:Destroy()
        return w
    end
    -- "С" and "х" in UTF-8, as the game's strings are
    local es, kha = "\208\161", "\209\133"
    local face = "Zeroes Three"
    check("the face is there", width("W", face) > 0, true)
    check("the face sets its Latin letters itself", width("W", face) ~= width("W", "Arial"), true)
    check("Cyrillic letters have their own widths in a face without them", width(es, face) ~= width(kha, face), true)
    LOG("TEST done: " .. failed .. " failed")
end)
