-- ott1UI Friends: RecentAllies module.
function RecentAllyInfoList()
    local entries = {}
    if not C_RecentAllies or not C_RecentAllies.GetRecentAllies then return entries end
    if C_RecentAllies.IsRecentAllyDataReady and not C_RecentAllies.IsRecentAllyDataReady() then return entries end
    for _, recent in ipairs(C_RecentAllies.GetRecentAllies() or {}) do
        local character = recent.characterData or {}
        local state = recent.stateData or {}
        local interaction = recent.interactionData and recent.interactionData.interactions
        local lastAction = interaction and interaction[1] and interaction[1].description
        local entry = {
            key = "RA:" .. tostring(character.guid or character.fullName or character.name),
            name = character.fullName or character.name or recent.name or "",
            detail = state.currentLocation or lastAction or "Recent Ally",
            online = state.isOnline, level = character.level, favorite = false,
            isWoW = true, faction = character.factionName,
            presenceIcon = state.isDND and FRIENDS_TEXTURE_DND or state.isAFK and FRIENDS_TEXTURE_AFK
                or state.isOnline and FRIENDS_TEXTURE_ONLINE or FRIENDS_TEXTURE_OFFLINE,
        }
        PrepareFriendEntry(entry)
        entries[#entries + 1] = entry
    end
    return entries
end

