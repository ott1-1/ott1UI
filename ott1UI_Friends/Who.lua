-- ott1UI Friends: Who module.
function SelectFriendsPage(page)
    currentPage = page
    if raidPanel then raidPanel:Hide() end
    for _, frameName in ipairs(EXTERNAL_PANELS) do
        local panel = _G[frameName]
        if panel then panel:Hide() end
    end
    if _G.FriendsFrameBattlenetFrame then
        _G.FriendsFrameBattlenetFrame:Show()
    end
    if page == "Who" then
        if list then list:Hide() end
        if friendsFrame.pageMessage then
            friendsFrame.pageMessage:SetText("Use the Blizzard Who search to find other players.")
            friendsFrame.pageMessage:Show()
        end
    elseif page == "Raid" then
        if list then list:Hide() end
        if friendsFrame.pageMessage then friendsFrame.pageMessage:Hide() end
        if InCombatLockdown and InCombatLockdown() then
            if raidPanel then raidPanel:Hide() end
        else
            BuildRaidRosterPanel()
            raidPanel:Show()
            RefreshRaidRoster()
        end
    elseif page == "Contacts" or page == "Friends" or page == "Recent Allies" then
        if list then list:Show() end
    else
        if list then list:Hide() end
        local nativeName = NATIVE_PANELS[page]
        local panel = nativeName and _G[nativeName]
        if panel and contentHost then
            panel:SetParent(contentHost)
            panel:ClearAllPoints()
            panel:SetAllPoints(contentHost)
            panel:SetFrameLevel(contentHost:GetFrameLevel() + 1)
            panel:Show()
            if page == "Ignore List" and IgnoreList_Update then IgnoreList_Update()
            elseif page == "Quick Join" and QuickJoinFrame_Update then QuickJoinFrame_Update()
            end
            StyleTextTree(panel)
            panel:Show()
        else
            if friendsFrame.pageMessage then friendsFrame.pageMessage:SetText(page .. " is unavailable."); friendsFrame.pageMessage:Show() end
        end
    end
    if friendsFrame.pageMessage and page ~= "Who" and page ~= "Raid" and (FRIEND_LIST_PAGES[page] or (NATIVE_PANELS[page] and _G[NATIVE_PANELS[page]])) then
        friendsFrame.pageMessage:Hide()
    end
    UpdateTabStyles()
    if page == "Contacts" or page == "Friends" or page == "Recent Allies" then RefreshList() end
end

