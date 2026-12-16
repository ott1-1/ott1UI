-- ott1UI Friends: Who module.
whoPanel = nil

function RefreshWhoResults()
    if not whoPanel or not whoPanel:IsShown() then return end
    local count, total = 0, 0
    if C_FriendList and C_FriendList.GetNumWhoResults then
        count, total = C_FriendList.GetNumWhoResults()
    end
    count, total = count or 0, total or count or 0
    whoPanel.resultCount:SetText(count .. " / " .. total .. " players")

    for _, row in ipairs(whoPanel.rows) do row:Hide() end
    for index = 1, count do
        local info = C_FriendList and C_FriendList.GetWhoInfo and C_FriendList.GetWhoInfo(index)
        if info then
            local row = whoPanel.rows[index]
            if not row then
                row = CreateFrame("Frame", nil, whoPanel.resultsContent)
                row:SetHeight(25)
                row.name = CreateText(row, "", 12)
                row.name:SetPoint("LEFT", row, "LEFT", 5, 0)
                row.name:SetWidth(135)
                row.level = CreateText(row, "", 12, { 0.8, 0.8, 0.8 })
                row.level:SetPoint("LEFT", row.name, "RIGHT", 2, 0)
                row.level:SetWidth(26)
                row.class = CreateText(row, "", 12, { 0.8, 0.8, 0.8 })
                row.class:SetPoint("LEFT", row.level, "RIGHT", 2, 0)
                row.class:SetWidth(88)
                row.area = CreateText(row, "", 12, { 0.65, 0.65, 0.65 })
                row.area:SetPoint("LEFT", row.class, "RIGHT", 2, 0)
                row.area:SetPoint("RIGHT", row, "RIGHT", -4, 0)
                row.area:SetJustifyH("RIGHT")
                whoPanel.rows[index] = row
            end
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", whoPanel.resultsContent, "TOPLEFT", 0, -((index - 1) * 26))
            row:SetPoint("TOPRIGHT", whoPanel.resultsContent, "TOPRIGHT", 0, -((index - 1) * 26))
            row.name:SetText(info.fullName or "")
            row.level:SetText(info.level and tostring(info.level) or "")
            row.class:SetText(info.classStr or "")
            row.area:SetText(info.area or "")
            row:Show()
        end
    end
    whoPanel.resultsContent:SetHeight(math.max(count * 26, 1))
end

function SearchWho()
    if not whoPanel then return end
    local query = strtrim(whoPanel.searchBox:GetText() or "")
    if query == "" then
        whoPanel.resultCount:SetText("Enter a name, guild, zone, or filter")
        return
    end
    if C_FriendList and C_FriendList.SendWho then
        C_FriendList.SendWho(query)
    elseif SendWho then
        SendWho(query)
    end
end

function BuildWhoPanel()
    if whoPanel then return end
    whoPanel = CreateFrame("Frame", nil, contentHost)
    whoPanel:SetAllPoints(contentHost)
    whoPanel.searchBox = CreateFrame("EditBox", nil, whoPanel, "BackdropTemplate")
    whoPanel.searchBox:SetPoint("TOPLEFT", whoPanel, "TOPLEFT", 2, -2)
    whoPanel.searchBox:SetSize(250, 26)
    whoPanel.searchBox:SetAutoFocus(false)
    whoPanel.searchBox:SetFont(FONT, 13, "THINOUTLINE")
    whoPanel.searchBox:SetTextColor(1, 1, 1)
    whoPanel.searchBox:SetTextInsets(7, 7, 0, 0)
    Backdrop(whoPanel.searchBox, { 0, 0, 0, 1 }, { 0.25, 0.25, 0.25, 1 })
    whoPanel.searchBox:SetScript("OnEnterPressed", function(self) SearchWho(); self:ClearFocus() end)
    whoPanel.searchBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    whoPanel.searchButton = CreateButton(whoPanel, "Search", 90, 26, SearchWho)
    whoPanel.searchButton:SetPoint("LEFT", whoPanel.searchBox, "RIGHT", 6, 0)
    whoPanel.resultCount = CreateText(whoPanel, "Enter a name, guild, zone, or filter", 12, { 0.65, 0.65, 0.65 })
    whoPanel.resultCount:SetPoint("TOPLEFT", whoPanel, "TOPLEFT", 4, -35)

    whoPanel.results = CreateFrame("ScrollFrame", nil, whoPanel, "UIPanelScrollFrameTemplate")
    ShiftScrollBarRight(whoPanel.results, 6)
    whoPanel.results:SetPoint("TOPLEFT", whoPanel, "TOPLEFT", 0, -54)
    whoPanel.results:SetPoint("BOTTOMRIGHT", whoPanel, "BOTTOMRIGHT", -24, 0)
    whoPanel.resultsContent = CreateFrame("Frame", nil, whoPanel.results)
    whoPanel.results:SetScript("OnSizeChanged", function(self, width)
        whoPanel.resultsContent:SetWidth(math.max(width - 4, 1))
    end)
    whoPanel.results:SetScrollChild(whoPanel.resultsContent)
    whoPanel.rows = {}
    whoPanel:Hide()
end

function SelectFriendsPage(page)
    currentPage = page
    if raidPanel then raidPanel:Hide() end
    if whoPanel then whoPanel:Hide() end
    for _, frameName in ipairs(EXTERNAL_PANELS) do
        local panel = _G[frameName]
        if panel then panel:Hide() end
    end
    if _G.FriendsFrameBattlenetFrame then
        _G.FriendsFrameBattlenetFrame:Show()
    end
    if page == "Who" then
        if list then list:Hide() end
        if friendsFrame.pageMessage then friendsFrame.pageMessage:Hide() end
        BuildWhoPanel()
        whoPanel:Show()
        RefreshWhoResults()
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

