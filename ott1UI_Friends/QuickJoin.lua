-- ott1UI Friends: QuickJoin module.
events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("FRIENDLIST_UPDATE")
events:RegisterEvent("BN_FRIEND_INFO_CHANGED")
events:RegisterEvent("BN_FRIEND_LIST_SIZE_CHANGED")
events:RegisterEvent("BN_INFO_CHANGED")
events:RegisterEvent("PLAYER_FLAGS_CHANGED")
events:RegisterEvent("BN_CUSTOM_MESSAGE_CHANGED")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("WHO_LIST_UPDATE")
events:RegisterEvent("SOCIAL_QUEUE_UPDATE")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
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
        end
        if addonName == "ott1UI_Friends" then
            StyleFriendsFrame()
            if C_AddOns and C_AddOns.LoadAddOn and C_AddOns.IsAddOnLoaded and not C_AddOns.IsAddOnLoaded("Blizzard_FriendsFrame") then
                C_AddOns.LoadAddOn("Blizzard_FriendsFrame")
            end
        elseif addonName == "Blizzard_FriendsFrame" then
            StyleFriendsFrame()
        end
        if addonName == "Blizzard_Menu" then AddAssignMenuOption() end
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
        -- The Who panel owns its list updates.
    elseif FRIEND_UPDATE_EVENTS[event] then
        if FRIEND_LIST_PAGES[currentPage] then
            RefreshList()
        else
            UpdateOwnStatusButton()
            UpdateFriendCount(FriendInfoList())
        end
    else
        return
    end
end)

if FriendsFrame then StyleFriendsFrame() end
