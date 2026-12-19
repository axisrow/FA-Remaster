-- AI Commander Mode (mods/ai-commander): the order mode's key. Ctrl-G comes with the mod where that key is free
-- (keymapper.lua beside); the key binding screen binds any other key. G alone is the game's Spread Attack in its three
-- key maps and is left to it.
keyActions['ai_commander_order'] = {
    action = 'UI_Lua import("/mods/ai-commander/lua/order.lua").Toggle()',
    category = 'ui',
}
