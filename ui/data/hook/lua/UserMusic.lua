-- FA Remastered, this fork: what the music plays, the battle or the peace, is in a saved game too, and comes back after a
-- load. The first frame of any game starts the peace music (gamemain.lua: OnFirstUpdate), so a battle saved came back with
-- the peace's cue. The save is ui/data/lua/savedscreen.lua's (Collect keeps what RemasterSavedMusic reads; Restore gives
-- it to this file before that first frame). The loaded game's first music plays what was saved: a battle saved, its cue
-- at once and its watch over the ticks the save has, the peace coming 200 ticks after the battle's last notice as before;
-- the peace saved, the peace, with the notices counted as they were.
-- Not kept: the place in a cue (the engine cannot wind a sound) and which cue of a list is next (one cue in each here).
local RemasterStartPeaceMusic = StartPeaceMusic
local RemasterKeptMusic = false  -- (what the save kept, until the loaded game's first music; nothing from then on)

function RemasterSavedMusic()
    return { start = BattleStart, notify = LastBattleNotify, events = BattleEventCounter }
end

function RemasterRestoreMusic(saved)
    RemasterKeptMusic = saved
end

-- The loaded game's first music is the game's own StartPeaceMusic (OnFirstUpdate). The game's function plays first and
-- the save's three values are put last, for the game's battle writes the tick of its own start. A battle saved, no peace
-- is started, only to be stopped at once by the battle's cue.
function StartPeaceMusic()
    local saved = RemasterKeptMusic
    RemasterKeptMusic = false
    if not saved then return RemasterStartPeaceMusic() end
    if saved.start == 0 then
        RemasterStartPeaceMusic()
    else
        StartBattleMusic()
    end
    BattleStart, LastBattleNotify, BattleEventCounter = saved.start, saved.notify, saved.events
end
