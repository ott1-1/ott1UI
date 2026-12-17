-- ott1UI Friends: QuickJoin module.
events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")

local LIVE_EVENTS = {
    "FRIENDLIST_UPDATE",
    "BN_FRIEND_INFO_CHANGED",
    "BN_FRIEND_LIST_SIZE_CHANGED",
    "BN_INFO_CHANGED",
    "PLAYER_FLAGS_CHANGED",
    "BN_CUSTOM_MESSAGE_CHANGED",
    "GROUP_ROSTER_UPDATE",
    "WHO_LIST_UPDATE",
    "SOCIAL_QUEUE_UPDATE",
    "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED",
    "IGNORELIST_UPDATE",
    "GUILD_ROSTER_UPDATE",
    "PLAYER_GUILD_UPDATE",
}

-- Presence, roster, and search events stay off until the friends window is open.
function SetFriendsEventsEnabled(enabled)
    if events._ott1Live == enabled then return end
    events._ott1Live = enabled
    if enabled then
        for i = 1, #LIVE_EVENTS do events:RegisterEvent(LIVE_EVENTS[i]) end
    else
        for i = 1, #LIVE_EVENTS do events:UnregisterEvent(LIVE_EVENTS[i]) end
        if StopWhoSearchTicker then StopWhoSearchTicker() end
    end
end

events:SetScript("OnEvent", function(_, event, addonName)
    if event == "ADDON_LOADED" then
        if addonName == "ott1UI_Friends" then
            ott1UIFriendsDB = ott1UIFriendsDB or {}
            db = ott1UIFriendsDB
            db.groups = db.groups or {}
            db.assignments = db.assignments or {}
            db.groupOrder = db.groupOrder or {}
            db.collapsed = db.collapsed or {}
            for i, group in ipairs(db.groups) do db.groupOrder[group] = db.groupOrder[group] or i end
            -- Older builds stored membership under session Battle.net IDs. Those
            -- IDs point at different people after a restart, so drop them.
            for key in pairs(db.assignments) do
                if type(key) == "string" and key:sub(1, 3) == "BN:" then db.assignments[key] = nil end
            end
            AddAssignMenuOption()
        end
        if addonName == "Blizzard_FriendsFrame" then InstallFriendsFrameHooks() end
        if addonName == "Blizzard_Menu" then AddAssignMenuOption() end
        return
    elseif not friendsFrame or not friendsFrame:IsShown() then
        return
    elseif event == "PLAYER_REGEN_DISABLED" then
        if currentPage == "Raid" then
            if raidPanel then raidPanel:Hide() end
            if list then list:Hide() end
            if friendsFrame and friendsFrame.pageMessage then friendsFrame.pageMessage:Hide() end
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if currentPage == "Raid" and friendsFrame and friendsFrame:IsShown() then
            SelectFriendsPage("Raid")
        end
    elseif event == "GROUP_ROSTER_UPDATE" then
        if currentPage == "Raid" and not (InCombatLockdown and InCombatLockdown()) then
            RefreshRaidRoster()
        elseif currentPage == "Quick Join" and QuickJoinFrame_Update then
            QuickJoinFrame_Update()
        end
    elseif event == "SOCIAL_QUEUE_UPDATE" then
        if currentPage == "Quick Join" and QuickJoinFrame_Update then QuickJoinFrame_Update() end
    elseif event == "WHO_LIST_UPDATE" then
        HandleWhoListUpdate()
    elseif event == "IGNORELIST_UPDATE" then
        if currentPage == "Ignore List" then RefreshIgnoreList() end
    elseif event == "GUILD_ROSTER_UPDATE" then
        UpdateGuildCount()
    elseif event == "PLAYER_GUILD_UPDATE" then
        RequestGuildRoster()
    elseif FRIEND_UPDATE_EVENTS[event] then
        InvalidateFriendSnapshot()
        ScheduleFriendsRefresh()
    else
        return
    end
end)

if FriendsFrame then InstallFriendsFrameHooks() end
