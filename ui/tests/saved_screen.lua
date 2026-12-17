-- The screen after a load (this fork: docs/macos-fork.md, "The screen after a load"). The engine's saved game keeps the
-- camera and the control groups; ui/data/lua/savedscreen.lua keeps the rest of the screen too, standing on the insides of
-- FAF's modules (controls.*, the Toggle* functions, GetCheck, GetMinimapState), which change at every sync with the
-- parent: this check shows that after a sync. Saved games themselves: ui/tests/saved_game.lua, whose fashion this
-- follows. The case after "--" (/savecase):
--   save:    a live game (--stage setup --session <a game's configuration> --seed 7): at tick 250 the screen set up (a
--            selection, a build order chosen, the build mode, the panels, the minimap off, the map split, the chat, the
--            idle list, the camera where the screen's edge moves it, the right view's camera, a camera position of the
--            game's own, a reason a recall cannot be asked for, the music of a battle), read as named values, which are
--            kept in the preferences; quick-saved
--   load:    the front end (--stage frontend --lua ... --game-lua ...): that save loaded, the screen's edge set to move
--            the view (moho64ui_EdgeScroll) and the mouse never telling the interface where it is, as it has not moved
--            since the load (savedscreen.lua: a pointer the interface was not told of reads as the screen's corner). Until
--            the interface is shown the view is locked, as the game locked it, and let go then; once the screen is put
--            back the music is read at once, as saved (the battle's cue: the game's first frame used to start the
--            peace's), then five notices come, as of a fight that goes on, and the reading below is not to call the music
--            different; the values are read again, each compared with the one before the save, the camera among them; an
--            arrow key moves the view at once, and the peace music comes back 200 ticks after the battle's last notice;
--            the engine's lines are asked for a wave at a place (a wave the cue does not hold, a place that is not a
--            finite number too), and the hook for the first music of a loaded game: a track at a place
--   edge:    as load, with the pointer telling the interface that it lies at the screen's left edge from the load on
--            (moho64ui_MouseMove: a full screen's way, without a window): under the loading picture the camera does not
--            move; the pointer leaving the edge as the interface is shown, the camera is where it was saved
--   hidden:  a live game (seed 8), in the peace's music: the minimap on, the screen read, the interface hidden,
--            quick-saved, the interface shown, that save loaded over the running game; the screen put back and read
--            again, the interface is shown again and the values kept under a hidden interface compared. The minimap is
--            among them, and read after the showing: under a hidden interface GetMinimapState gives false whatever the
--            player chose, and a save made so once switched the minimap off after its load.
--   left:    the player's own way (--stage setup --size 1920x1080 --lua ... --lua-again --game-lua ... --seed 9): a game
--            launched from the skirmish lobby, at tick 250 the screen set up and saved as ScreenLeft, left for the menu
--            (ExitGame); the lobby again from the main menu, its Load button, that save in the dialog's file picker:
--            loaded, and compared as in load
-- Every case that loads waits for savedscreen.lua to read the screen again (1.5 seconds after the restore, compared with
-- the save) and asks for no difference, before anything of the screen is changed there.
-- The game's speed is among the values where the session's is adjustable (GameSpeed = "adjustable"); else it stays.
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
local function Arg(name) return (GetCommandLineArg(name, 1) or {})[1] end
local case = Arg("/savecase") or "save"
local function Finish()
    LOG("TEST done: " .. failed .. " failed")
    ExitApplication()
end
local function WaitFor(cond, frames)
    for i = 1, frames do
        if cond() then return true end
        WaitFrames(1)
    end
    return cond() and true or false
end
local function Tick(tick) return WaitFor(function() return GameTick() >= tick end, 100000) end
local function File(name)
    return GetSpecialFilePath(import('/lua/user/prefs.lua').GetCurrentProfile().Name, name, "SaveGame")
end
local Game = '/lua/ui/game/'
local function of(name) return import(Game .. name .. '.lua') end
local function NoEdgeScroll()  -- (run in a window, where the pointer at its edge would scroll the camera)
    ConExecute("ui_ScreenEdgeScrollView 0")
    ConExecute("ui_ArrowKeysScrollView 0")
end

if not rawget(_G, "SessionIsActive") or not SessionIsActive() then
    ForkThread(function()
        WaitSeconds(0.5)
        if case == "load" or case == "edge" then
            local ok, code, text = LoadSavedGame(File("ScreenTest"))
            check("the save loads", ok and true or tostring(code) .. " " .. tostring(text), true)
            if not ok then return Finish() end
            WaitSeconds(90)
            LOG("TEST FAIL the main menu was not left for the loaded game")
        elseif case == "left" then
            -- (the lobby as ui/tests/lobby_secondvisit.lua drives it: made here at the first visit, and from the main menu's
            -- Skirmish button after the game; then its Load button, the save chosen in the dialog's file picker)
            local function upvalue(fn, name)
                if type(fn) ~= 'function' then return nil end
                for i = 1, 200 do
                    local n, v = debug.getupvalue(fn, i)
                    if not n then break end
                    if n == name then return v end
                end
            end
            local lobby, launched = import('/lua/ui/lobby/lobby.lua'), GetFrontEndData('saved_screen_left')
            if not launched then
                lobby.CreateLobby('None', 0, 'Tester', nil, nil, GetFrame(0), function() end)
                lobby.HostGame("Tester's Skirmish", '/maps/SCMP_009/SCMP_009_scenario.lua', true)
            else
                local menu
                for i = 1, 600 do
                    menu = import('/lua/ui/menus/main.lua')
                    if menu.ButtonSkirmish then break end
                    WaitFrames(1)
                end
                WaitFrames(60)
                menu.ButtonSkirmish()
            end
            local GUI
            for i = 1, 600 do
                GUI = upvalue(lobby.SetRuleTitleText, 'GUI')
                if type(GUI) == 'table' and GUI.uiCreated then
                    WaitFrames(30)
                    break
                end
                GUI = nil
                WaitFrames(1)
            end
            check("the lobby is up", GUI ~= nil, true)
            if not GUI then return Finish() end
            if not launched then
                GUI.launchGameButton:OnClick(GUI.launchGameButton)
                WaitSeconds(90)
                LOG("TEST FAIL the lobby's launch did not start the game")
                return Finish()
            end
            GUI.loadButton:OnClick(GUI.loadButton)
            WaitFrames(10)
            local picker = false
            GetFrame(0):ApplyFunction(function(control)  -- (as ui/tests/saved_game.lua finds it: no place of the dialog's is fixed)
                if control.DoSelectBehavior and control.SetFilename then picker = control end
            end)
            check("the lobby's Load dialog is open, with its file picker", picker ~= false, true)
            if not picker then return Finish() end
            picker:SetFilename('ScreenLeft')
            WaitFrames(5)
            picker:DoSelectBehavior()
            WaitSeconds(90)
            LOG("TEST FAIL the lobby was not left for the loaded game")
        end
        Finish()
    end)
    return
end

-- The screen as named values, each a line of text. Read with the interface shown: under a hidden interface every panel
-- is taken in, the minimap's window among them.
local function CameraText()
    local s = GetCamera('WorldCamera'):SaveSettings()
    return string.format('%.1f %.1f %.1f %.2f %.4f %.4f', s.Focus.x, s.Focus.y, s.Focus.z, s.Zoom, s.Heading, s.Pitch)
end
local order = { 'selected', 'command', 'buildMode', 'construction', 'scoreHidden', 'mfdHidden', 'menuBarHidden', 'groupsHidden',
                'econHidden', 'avatarsHidden', 'objectivesHidden', 'minimap', 'split', 'camera2', 'cameraPositions', 'recall', 'reclaim', 'idle',
                'speed', 'uiHidden', 'chat', 'music', 'camera' }
-- What a save made with the interface hidden keeps too (the panels under it are not kept then: docs/macos-fork.md)
local kept = { 'selected', 'command', 'buildMode', 'construction', 'minimap', 'split', 'camera2', 'cameraPositions', 'recall', 'reclaim', 'idle',
               'speed', 'uiHidden', 'chat', 'music', 'camera' }
local function Screen()
    local s = {}
    local function read(name, fn)
        local ok, v = pcall(fn)
        s[name] = ok and tostring(v) or nil
        if not ok then check("the screen is read, " .. name, tostring(v), "read") end
    end
    local function hidden(control) return control and tostring(control:IsHidden()) or 'none' end  -- (none: no such panel in this game)
    read('selected', function()
        local ids = {}
        for _, u in GetSelectedUnits() or {} do table.insert(ids, u:GetEntityId()) end
        table.sort(ids)
        return table.concat(ids, ' ')
    end)
    read('command', function()
        local a = of('commandmode').GetCommandMode()
        return a[1] and (a[1] .. ' ' .. tostring(a[2] and a[2].name)) or 'none'
    end)
    read('buildMode', function() return of('buildmode').IsInBuildMode() end)
    read('construction', function()
        local c = of('construction').controls
        local top, tab = 'none', 'none'
        for _, name in pairs({ 'construction', 'selection', 'enhancement' }) do
            if c[name .. 'Tab'] and c[name .. 'Tab']:IsChecked() then top = name end
        end
        for _, t in pairs(c.tabs or {}) do
            if t:IsChecked() then tab = tostring(t.ID) end
        end
        return top .. ' ' .. tab .. ' ' .. tostring(c.choices and c.choices.top)
    end)
    read('scoreHidden', function() return hidden(of('score').controls and of('score').controls.bg) end)
    read('mfdHidden', function() return hidden(of('multifunction').controls and of('multifunction').controls.bg) end)
    read('menuBarHidden', function() return hidden(of('tabs').controls and of('tabs').controls.parent) end)
    read('groupsHidden', function() return hidden(of('controlgroups').controls and of('controlgroups').controls.container) end)
    read('econHidden', function() return hidden(of('economy').GUI and of('economy').GUI.bg) end)
    read('avatarsHidden', function() return hidden(of('avatars').controls and of('avatars').controls.avatarGroup) end)
    read('objectivesHidden', function() return hidden(of('objectives2').controls and of('objectives2').controls.bg) end)
    read('minimap', function() return of('minimap').GetMinimapState() end)
    read('split', function() return of('borders').mapSplitState end)
    read('camera2', function()  -- (the right view's camera in a split map; the pitch is left out, as in camera's place below)
        local c = GetCamera('WorldCamera2')
        if not c then return 'none' end
        local s = c:SaveSettings()
        return string.format('%.1f %.1f %.1f %.2f', s.Focus.x, s.Focus.y, s.Focus.z, s.Zoom)
    end)
    read('cameraPositions', function()  -- (the game's own camera positions, its keys 1 to 9)
        local out = {}
        for id, settings in import('/lua/usercamera.lua').StoredCameraSettings or {} do
            local f = settings.Focus
            table.insert(out, tostring(id) .. ': ' .. string.format('%.1f %.1f %.1f %.2f', f.x, f.y, f.z, settings.Zoom))
        end
        table.sort(out)
        return table.concat(out, ' ; ')
    end)
    read('recall', function() return of('diplomacy').GetCannotRequestRecallReason() or 'none' end)
    read('reclaim', function() return import(Game .. 'worldview.lua').viewLeft.ShowingReclaim end)
    read('idle', function()
        local out = {}
        for _, id in pairs({ 'engineer', 'factory' }) do
            local box = of('avatars').GetCheck(id)
            out[id] = box and tostring(box:IsChecked()) or 'none'
        end
        return out.engineer .. ' ' .. out.factory
    end)
    read('speed', function() return GetGameSpeed() end)
    read('uiHidden', function() return of('gamemain').gameUIHidden end)
    read('chat', function()
        local model = import(Game .. 'chat/ChatModel.lua').GetSingleton()
        return tostring(model.WindowVisible()) .. ' ' .. tostring(model.Pinned()) .. ' ' .. tostring(model.Recipient()) .. ' ' .. table.getn(model.History())
    end)
    read('music', function()  -- (the battle began at a tick or 0; the last battle notice's tick; the notices counted; the track playing)
        local m = import('/lua/UserMusic.lua').RemasterSavedMusic()
        return 'start ' .. m.start .. ' notice ' .. m.notify .. ' events ' .. m.events .. ' track ' .. tostring(m.track)
    end)
    read('camera', CameraText)
    return s
end
local function Compare(what, got, want, names)
    for _, name in pairs(names or order) do check(name .. " " .. what, got[name], want[name]) end
end

-- The screen set up; every step on its own, a failing one a failed check and the others going on.
local function Prepare(minimapOn)
    local construction, chat = of('construction'), import(Game .. 'chat/ChatController.lua')
    local Score, Mfd, TabBar, Econ, Avatars, Groups, Objectives = of('score'), of('multifunction'), of('tabs'), of('economy'), of('avatars'), of('controlgroups'), of('objectives2')
    local function set(what, fn)
        local ok, why = pcall(fn)
        check("the screen set up, " .. what, ok and true or tostring(why), true)
    end
    -- a panel as wanted, shown or collapsed (each of these toggles flips its panel: a hidden one is shown by the same call)
    local function panel(control, flip, collapsed)
        if control and control:IsHidden() ~= collapsed then flip(false) end
    end
    local function minimapAs(shown)
        local m = of('minimap')
        if m.GetMinimapState() ~= shown then m.ToggleMinimap() end
    end
    local function idleList(open)
        local box = of('avatars').GetCheck('engineer')
        if box and box:IsChecked() ~= open then box:SetCheck(open) end
    end
    set('the split map', function() of('borders').SplitMapGroup(true, true) end)
    set('the reclaim labels', function() of('reclaim').ShowReclaim(true) end)
    WaitSeconds(0.5)
    set("the right view's camera", function()
        local camera = GetCamera('WorldCamera2')
        local s = camera:SaveSettings()
        s.Focus = Vector(760, 20, 760)
        s.Zoom = 30
        camera:RestoreSettings(s)
    end)
    -- the player's units: the commander, an engineer and a factory where there are (a skirmish's start has the commander alone)
    set('the units found', function() UISelectionByCategory("ALLUNITS", false, false, false, false) end)
    WaitSeconds(0.3)
    local all = GetSelectedUnits() or {}
    set('the units selected', function()
        local chosen = {}
        for _, category in pairs({ categories.COMMAND, categories.ENGINEER - categories.COMMAND, categories.FACTORY - categories.EXPERIMENTAL }) do
            for _, u in pairs(all) do
                if EntityCategoryContains(category, u) then table.insert(chosen, u) break end
            end
        end
        if chosen[1] then SelectUnits(chosen) end
    end)
    WaitSeconds(0.5)
    set('the build tabs', function() construction.SetCurrentTechTab(2) end)
    set("the panel's scroll", function()
        local choices = construction.controls.choices
        if choices then choices.top = 3 choices:CalcVisible() end
    end)
    set('the score panel shown', function() panel(Score.controls and Score.controls.bg, Score.ToggleScoreControl, false) end)
    set('the multi-function panel collapsed', function() panel(Mfd.controls and Mfd.controls.bg, Mfd.ToggleMFDPanel, true) end)
    set('the menu bar collapsed', function() panel(TabBar.controls and TabBar.controls.parent, TabBar.ToggleTabDisplay, true) end)
    set('the economy panel collapsed', function() panel(Econ.GUI and Econ.GUI.bg, Econ.ToggleEconPanel, true) end)
    set('the avatars collapsed', function() panel(Avatars.controls and Avatars.controls.avatarGroup, Avatars.ToggleAvatars, true) end)
    set('a control group made', function() import(Game .. 'selection.lua').AddSelectionSet('1', GetSelectedUnits()) end)
    set('control groups collapsed', function() panel(Groups.controls and Groups.controls.container, Groups.ToggleControlGroups, true) end)
    set('the objectives panel shown', function() panel(Objectives.controls and Objectives.controls.bg, Objectives.ToggleObjectives, false) end)
    set('the minimap', function() minimapAs(minimapOn) end)
    -- the chat before the build mode: an open chat window takes the keyboard focus, which ends the build mode
    set('the chat open', function()
        chat.AppendLocalSystemMessage('a check of the screen')
        chat.SetPinned(true)
        chat.SetRecipient('allies')
        chat.OpenWindow()
    end)
    set('the build mode', function() of('buildmode').ToggleBuildMode() end)
    set('a build order chosen', function() of('commandmode').StartCommandMode('build', { name = 'ueb1103' }) end)
    set("the game's speed", function() SetGameSpeed(1) end)
    set('the idle list open', function() idleList(true) end)
    -- the panel's tabs last (a commander alone has the enhancements view, with its three slots)
    set("the view 'enhancement'", function()
        local tab = construction.controls.enhancementTab
        if tab and not tab:IsChecked() then tab:SetCheck(true) end
    end)
    set("the slot 'RCH'", function()
        local tab = construction.GetTabByID('RCH')
        if tab and not tab:IsChecked() then tab:SetCheck(true) end
    end)
    -- in from the map's corner, where the screen's edge moves the camera (at the start's distance, over the middle, it
    -- cannot)
    set("the camera where the screen's edge moves it", function()
        local camera = GetCamera('WorldCamera')
        local s = camera:SaveSettings()
        s.Zoom = 25
        s.Focus = Vector(s.Focus.x - 120, s.Focus.y, s.Focus.z - 120)
        camera:RestoreSettings(s)
    end)
    -- the game's own camera position 1 keeps the camera where it was just put (the game's SaveCameraPosition)
    set('a camera position kept by the game', function() import('/lua/usercamera.lua').SaveCameraPosition(1) end)
    set("the recall's reason", function() of('diplomacy').SetCannotRequestRecallReason('gate') end)
end

-- The game saved as `name`: the engine's answer once the file is written (InternalSaveGame calls done(worked, error) then;
-- a file of an earlier run is there until then, and cannot be taken away by a script)
local function Save(name)
    local said = false
    InternalSaveGame(File(name), name, function(worked, text) said = tostring(worked) .. " " .. tostring(text) end)
    if not WaitFor(function() return said ~= false end, 2000) then return "no answer" end
    return said
end

-- The music of a battle: more notices in one bout than the game's threshold (UserMusic.lua: NotifyBattle).
local function BattleMusic()
    local ok, why = pcall(function()
        local music = import('/lua/UserMusic.lua')
        for i = 1, 21 do music.NotifyBattle() end
    end)
    check("the screen set up, the music of a battle", ok and true or tostring(why), true)
end

local key, keyHidden, keyLeft = "moho64ui_test_saved_screen", "moho64ui_test_saved_screen_hidden", "moho64ui_test_saved_screen_left"

if rawget(_G, 'moho64ui_loadedGame') then
    ForkThread(function()
        local gamemain, worldview = of('gamemain'), of('worldview')
        local edgeCase = case == "edge"
        local edgeOn = case == "load" or edgeCase  -- (a full screen's edge set to move the view, as a live window sets it)
        if edgeOn then
            ConExecute("ui_ScreenEdgeScrollView 1")
            moho64ui_EdgeScroll(true)
        end
        if edgeCase then moho64ui_MouseMove(0, 500) end  -- (the pointer lies at the screen's left edge from now on)
        local hiddenCase = case == "hidden"
        local was = GetPreference(hiddenCase and keyHidden or case == "left" and keyLeft or key) or {}
        check("the screen before the save is kept", was.selected ~= nil, true)
        if was.selected == nil then return Finish() end
        -- Under the loading picture, until the interface is shown, the view is locked as the game locked it: the pointer at
        -- the edge and the arrow keys move nothing there. (The screen put back selects the units in that same frame; in
        -- hidden the interface is hidden again from then on.)
        -- (the camera's place as the pointer and the keys would move it: the focus, the zoom, the heading. The pitch is
        -- left out here: in a split game the view is whole until the screen is put back, and a whole view reads the
        -- camera's pitch as another: 0.9228 for the 0.9457 saved)
        local function Place(text) return string.gsub(text, ' %S+$', '') end
        local moved, locked, savedPlace = false, true, Place(was.camera)
        while gamemain.gameUIHidden and not (GetSelectedUnits() or {})[1] do
            if Place(CameraText()) ~= savedPlace then moved = true end
            locked = locked and worldview.IsInputLocked()
            WaitFrames(1)
        end
        if edgeCase then moho64ui_MouseMove(600, 400) end  -- (the pointer leaves the edge as the interface is shown)
        check("the view is locked until the interface is shown", locked, true)
        check("the camera does not move under the loading picture", moved, false)
        check("the view is let go as the interface is shown", WaitFor(function() return not worldview.IsInputLocked() end, 60), true)
        -- nothing is selected in a loaded game before its screen is put back
        check("the screen is put back", WaitFor(function() return (GetSelectedUnits() or {})[1] ~= nil end, 3000), true)
        if case == "load" then
            -- the music as saved, read at once; then five notices, as of a fight that goes on, before the reading (1.5
            -- seconds after the restore), which is not to call the music different: its notices are counted as the game goes
            check("the music is back at once", Screen().music, was.music)
            local music = import('/lua/UserMusic.lua')
            for i = 1, 5 do music.NotifyBattle() end
            was.music = Screen().music  -- (the notices since: the game's own, from here on)
        end
        -- (savedscreen.lua reads the screen again 1.5 seconds after the restore and compares it with the save, field by
        -- field; that reading is awaited before anything of the screen is changed here)
        local screen = import('/moho64ui/lua/savedscreen.lua')
        check("the screen is read again after the load", WaitFor(function() return screen.Checked end, 6000), true)
        check("the screen read again is as it was saved", table.concat(screen.Differences, ' | '), '')
        if hiddenCase then
            check("the interface is hidden as it was saved", gamemain.gameUIHidden, true)
            gamemain.HideGameUI('off')
            WaitSeconds(1)
        end
        Compare(hiddenCase and "as before the interface was hidden" or "as before the save", Screen(), was, hiddenCase and kept or order)
        if edgeOn then  -- (nothing waits for the mouse once the interface is shown: the keys work at once)
            local before = CameraText()
            ConExecute("ui_ArrowKeysScrollView 1")
            moho64ui_Key(316, nil, "down")
            local moved = WaitFor(function() return CameraText() ~= before end, 300)
            moho64ui_Key(316, nil, "up")
            check("an arrow key moves the view", moved, true)
        end
        if case == "load" then  -- (the battle's watch went on from the ticks the save has)
            local music = import('/lua/UserMusic.lua')
            local notice = music.RemasterSavedMusic().notify
            -- (not before 200 ticks, and before this wait gives up at 240: the game's watch looks at its timer once a real
            -- second, and in a window the game's time runs ahead of the real one after a load, so one look is more than ten
            -- ticks there: 219 were read in the game's window, where the bound was 215)
            WaitFor(function() return music.RemasterSavedMusic().start == 0 or GameTick() > notice + 240 end, 400000)
            local after = GameTick() - notice
            check("the peace music comes back 200 ticks after the battle's last notice", music.RemasterSavedMusic().start == 0 and after >= 200 and after < 240 or 'at ' .. after, true)
            -- (the engine's own, which the music's return stands on: a sound asked for one wave of its cue at one place plays
            -- that wave from there, and a playing sound tells its wave and its place. Without a window nothing is mixed, so
            -- the place stays where it was asked)
            local asked = PlaySound(Sound({Bank = 'Music', Cue = 'Battle', Wave = 'Music#5', At = 37.5}))
            local wave, place, length = moho64ui_SoundOf(asked)
            check("a sound asked for a wave at a place", tostring(wave) .. ' at ' .. tostring(place), 'Music#5 at 37.5')
            check("and it tells how long that wave is", length and length > 191 and length < 192, true)
            -- (a cue that holds the wave asked for nowhere is played as any play plays it, its own pick from its start: a
            -- save made in the three seconds before the peace's cue keeps a battle's track, which the peace's cue does not hold)
            local own = PlaySound(Sound({Bank = 'Music', Cue = 'Battle', Wave = 'Music#1', At = 37.5}))
            local ownWave, ownPlace = moho64ui_SoundOf(own)
            check("a cue without the wave asked for plays its own pick, from its start",
                  own ~= nil and ownWave ~= nil and ownWave ~= 'Music#1' and ownPlace == 0 or tostring(own) .. ' ' .. tostring(ownWave) .. ' at ' .. tostring(ownPlace), true)
            -- (a place that is not a finite number is not asked of the mixer: the wave from its start. This Lua has no
            -- math.huge: 1 / 0 is that number)
            local endless = PlaySound(Sound({Bank = 'Music', Cue = 'Battle', Wave = 'Music#5', At = 1 / 0}))
            local endlessWave, endlessPlace = moho64ui_SoundOf(endless)
            check("a place that is not a finite number begins the wave at its start", tostring(endlessWave) .. ' at ' .. tostring(endlessPlace), 'Music#5 at 0')
            -- (through the hook, as a loaded game's first music goes: the game's function asked for the saved track at the saved
            -- place. The game's PlayMusic waits its three seconds first; in a window the place has gone on a little by the reading)
            local saved = music.RemasterSavedMusic()
            saved.track, saved.at = 'Music#1', 37.5
            music.RemasterRestoreMusic(saved)
            music.StartPeaceMusic()
            WaitFor(function() return music.RemasterSavedMusic().track == 'Music#1' end, 900)
            local first = music.RemasterSavedMusic()
            check("the loaded game's first music is the saved track at the saved place",
                  first.track == 'Music#1' and first.at >= 37.5 and first.at < 39 or tostring(first.track) .. ' at ' .. tostring(first.at), true)
        end
        Finish()
    end)
    return
end

ForkThread(function()
    local gamemain = of('gamemain')
    NoEdgeScroll()
    Tick(250)
    WaitFor(function() return not gamemain.gameUIHidden end, 3000)  -- (the opening's end)
    local hiddenCase = case == "hidden"
    if case == "left" then  -- (the player's way: the screen set up and saved, then the game left for the menu)
        Prepare(false)
        BattleMusic()
        WaitSeconds(1.5)
        local before = Screen()
        SetPreference(keyLeft, before)
        local said = Save('ScreenLeft')
        LOG("TEST note the save: " .. said)
        check("the save is written", string.find(said, "^true") ~= nil, true)
        SetFrontEndData('saved_screen_left', true)
        WaitSeconds(0.5)
        ExitGame()
        return
    end
    Prepare(hiddenCase)  -- (hidden: saved in the peace's music)
    if not hiddenCase then BattleMusic() end
    WaitSeconds(1.5)
    local before = Screen()
    for _, name in pairs(order) do LOG("TEST note before the save, " .. name .. ": " .. tostring(before[name])) end
    SetPreference(hiddenCase and keyHidden or key, before)
    local name = hiddenCase and "ScreenHidden" or "ScreenTest"
    if hiddenCase then
        gamemain.HideGameUI('on')
        WaitSeconds(1.5)
        check("the interface is hidden at the save", gamemain.gameUIHidden, true)
    end
    local said = Save(name)
    LOG("TEST note the save: " .. said)
    check("the save is written", string.find(said, "^true") ~= nil, true)
    if not hiddenCase then return Finish() end
    gamemain.HideGameUI('off')
    WaitSeconds(0.5)
    local ok, code, text = LoadSavedGame(File(name))
    check("the save loads over the running game", ok and true or tostring(code) .. " " .. tostring(text), true)
    if not ok then return Finish() end
    WaitSeconds(40)
    LOG("TEST FAIL the running game was not left for the loaded one")
    Finish()
end)
