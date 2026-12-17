-- FA Remastered, this fork: what the music plays is in a saved game too, and comes back after a load: the battle or the
-- peace, the track that played and the place in it. The first frame of any game starts the peace music (gamemain.lua:
-- OnFirstUpdate), so a battle saved came back with the peace's cue. And each of the game's two cues holds several tracks
-- (four of the battle, five of the peace), of which the engine takes one at random at every play: a load began another
-- one, from its beginning.
-- The save is ui/data/lua/savedscreen.lua's (Collect keeps what RemasterSavedMusic reads; Restore gives it to this file
-- before that first frame). The loaded game's first music plays what was saved: the track that played, from where it was
-- in it, asked of the engine by "Wave" and "At" in the cue's table (ui/user/sound_bindings.cpp, PlaySound; marked
-- [soundwave] in the engine's sound files). A battle saved, its watch goes on over the ticks the save has, the peace
-- coming 200 ticks after the battle's last notice as before; the peace saved, the peace, with the notices counted as
-- they were.
-- Not kept: which cue of a list is next (one cue in each here). Nothing is asked where no track played at the save. And
-- where the cue does not hold the track saved (the game's PlayMusic keeps a battle's track sounding for the three seconds
-- before the peace's cue, so a save made then asks the peace's cue for a battle's track) or the engine does not know the
-- one saved, the cue's own pick is played, as at any start.
local RemasterStartPeaceMusic = StartPeaceMusic
local RemasterKeptMusic = false  -- (what the save kept, until the loaded game's first music; nothing from then on)
local RemasterTrack, RemasterAt  -- what that first music is asked for, while the game's function plays it

function RemasterSavedMusic()
    local track, at
    local soundOf = rawget(_G, 'moho64ui_SoundOf')
    if currentMusic and soundOf then track, at = soundOf(currentMusic) end
    return { start = BattleStart, notify = LastBattleNotify, events = BattleEventCounter, track = track, at = at }
end

function RemasterRestoreMusic(saved)
    RemasterKeptMusic = saved
end

-- The game's function plays the cue its list names, by the engine's pick; the loaded game's first music is to be the
-- saved track at the saved place: for that one play a copy of the cue's table, with "Wave" and "At", stands in the list.
local function RemasterPlayAsked(cues, index, play)
    local cue = cues[index]
    if not RemasterTrack or type(cue) ~= 'table' then return play() end
    local asked = {}
    for key, value in cue do asked[key] = value end
    asked.Wave, asked.At = RemasterTrack, RemasterAt
    cues[index] = asked
    play()
    cues[index] = cue
end

-- The loaded game's first music is the game's own StartPeaceMusic (OnFirstUpdate). The game's function plays first and
-- the save's three values are put last, for the game's battle writes the tick of its own start. A battle saved, no peace
-- is started, only to be stopped at once by the battle's cue.
function StartPeaceMusic()
    local saved = RemasterKeptMusic
    RemasterKeptMusic = false
    if not saved then return RemasterStartPeaceMusic() end
    RemasterTrack, RemasterAt = saved.track, saved.at
    if saved.start == 0 then
        RemasterPlayAsked(PeaceCues, PeaceCueIndex, RemasterStartPeaceMusic)
    else
        RemasterPlayAsked(BattleCues, BattleCueIndex, StartBattleMusic)
    end
    RemasterTrack, RemasterAt = nil, nil
    BattleStart, LastBattleNotify, BattleEventCounter = saved.start, saved.notify, saved.events
end
