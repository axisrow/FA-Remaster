-- FA Remastered, this fork: a loaded game's view stays locked, as the game locked it, until its interface is shown.
-- The game locks the view as it makes the screen (gamemain.lua: CreateUI: LockInput above, which stops every input, the
-- keys with the pointer, and hides the cursor) and unlocks it at its first frame (OnFirstUpdate), while the interface is
-- still hidden for its opening animations under the loading picture: for those 3.5 seconds the view answered the pointer
-- and the keys, unseen, and a pointer at the edge of a full screen slid the camera away.
-- ui/data/lua/savedscreen.lua asks for the hold as a loaded game's screen is restored (RemasterKeepLockedUntilShown) and
-- ends it as the interface is shown (RemasterUnlockInputNow). Nothing is unlocked that the game did not ask for: its
-- unlocking asked meanwhile is answered then, and a lock of its own in between withdraws what it asked. Any other game
-- is as it was.
local RemasterUnlockInput, RemasterLockInput = UnlockInput, LockInput
local RemasterOpening, RemasterAsked = false, false

function UnlockInput()
    if not RemasterOpening then return RemasterUnlockInput() end
    RemasterAsked = true  -- (kept: answered as the interface is shown)
end

function LockInput()
    RemasterAsked = false  -- (the game's latest word is the one answered)
    return RemasterLockInput()
end

function RemasterKeepLockedUntilShown()
    RemasterOpening = true
end

function RemasterUnlockInputNow()
    RemasterOpening = false
    if not RemasterAsked then return end
    RemasterAsked = false
    return RemasterUnlockInput()
end
