-- FA Remastered, this fork: what the music plays, the battle or the peace, is in a saved game too, and comes back after a
-- load. The first frame of any game starts the peace music (gamemain.lua: OnFirstUpdate), so a battle saved came back with
-- the peace's cue. The save is ui/data/lua/savedscreen.lua's (Collect keeps what SavedMusic reads; Restore gives it to
-- this file before that first frame). The loaded game's first music plays what was saved: a battle saved, its cue at once
-- and its watch over the ticks the save has, the peace coming 200 ticks after the battle's last notice as before; the
-- peace saved, the peace, with the notices counted as they were.
-- Not kept: the place in a cue (the engine cannot wind a sound) and which cue of a list is next (one cue in each here).
local RemasterStartPeaceMusic, RemasterStartBattleMusic = StartPeaceMusic, StartBattleMusic
local RemasterSavedMusic = false  -- (what the save kept, until the loaded game's first music)

function SavedMusic()
    return { start = BattleStart, notify = LastBattleNotify, events = BattleEventCounter }
end

function RestoreMusic(saved)
    RemasterSavedMusic = saved or false
end

local function first()  -- (what the save kept, at the loaded game's first music; nothing from then on)
    local saved = RemasterSavedMusic
    RemasterSavedMusic = false
    return saved
end

function StartBattleMusic()
    first()
    return RemasterStartBattleMusic()
end

function StartPeaceMusic()
    RemasterStartPeaceMusic()
    local saved = first()
    if not saved then return end
    BattleStart, LastBattleNotify, BattleEventCounter = saved.start, saved.notify, saved.events
    if saved.start ~= 0 then
        StartBattleMusic()
        BattleStart = saved.start  -- (the tick of the save, not of this first frame)
    end
end
