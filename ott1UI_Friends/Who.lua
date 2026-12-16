-- ott1UI Friends: Who module.
whoPanel = nil
whoHasSearchedThisSession = false
whoSearchTicker = nil
whoPendingQuery = nil
whoLastSuccessfulQuery = nil
whoSawCacheClear = false

function WhoResultSnapshot()
    local count, total = 0, 0
    local getNumWhoResults = C_FriendList and C_FriendList.GetNumWhoResults
    if getNumWhoResults then count, total = getNumWhoResults() end
    count, total = count or 0, total or count or 0
    local firstName, lastName = "", ""
    local getWhoInfo = C_FriendList and C_FriendList.GetWhoInfo
    if count > 0 and getWhoInfo then
        local first = getWhoInfo(1)
        local last = count > 1 and getWhoInfo(count) or first
        firstName = first and first.fullName or ""
        lastName = last and last.fullName or ""
    end
    return count, total, firstName, lastName
end

function StopWhoSearchTicker()
    if whoSearchTicker then
        whoSearchTicker:Cancel()
        whoSearchTicker = nil
    end
end

function ClearWhoResults(message)
    if not whoPanel then return end
    for _, row in ipairs(whoPanel.rows) do row:Hide() end
    whoPanel.resultsContent:SetHeight(1)
    whoPanel.resultCount:SetText(message or "")
end

function RefreshWhoResults()
    if not whoPanel or not whoPanel:IsShown() then return end
    if not whoHasSearchedThisSession then
        ClearWhoResults("Enter a name, guild, zone, or filter")
        return
    end
    local count, total = WhoResultSnapshot()
    whoLastSuccessfulQuery = whoPendingQuery or whoLastSuccessfulQuery
    whoPendingQuery = nil
    StopWhoSearchTicker()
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

function HandleWhoListUpdate()
    if not whoPendingQuery then
        RefreshWhoResults()
        return
    end
    local count, total = WhoResultSnapshot()
    if count == 0 and total == 0 then
        -- WoW may emit an update while clearing the previous result set, before
        -- the response to the new query arrives. Keep the pending state here.
        whoSawCacheClear = true
        return
    end
    RefreshWhoResults()
end

function SearchWho()
    if not whoPanel then return end
    local query = strtrim(whoPanel.searchBox:GetText() or "")
    if query == "" then
        StopWhoSearchTicker()
        ClearWhoResults("Enter a name, guild, zone, or filter")
        return
    end
    -- Keep Who replies in the addon UI so every search, including a repeat
    -- of the same filter, raises WHO_LIST_UPDATE for this panel.
    if C_FriendList and C_FriendList.SetWhoToUi then
        C_FriendList.SetWhoToUi(true)
    elseif SetWhoToUI then
        SetWhoToUI(1)
    end
    whoHasSearchedThisSession = true
    -- Drop any in-flight ticker before it can nil whoSearchTicker and orphan this search.
    StopWhoSearchTicker()
    local previousCount, previousTotal, previousFirst, previousLast = WhoResultSnapshot()
    local canUseCurrentResults = query == whoLastSuccessfulQuery
    whoPendingQuery = query
    whoSawCacheClear = false
    ClearWhoResults("Searching...")
    if C_FriendList and C_FriendList.SendWho then
        C_FriendList.SendWho(query)
    elseif SendWho then
        SendWho(query)
    end

    -- Watch the API cache as well as WHO_LIST_UPDATE. Capped replies can update
    -- the cache before the normal UI event arrives. An empty cache can also be
    -- a transient clear, so only accept it after it remains empty for a while.
    if whoPendingQuery and C_Timer and C_Timer.NewTicker then
        local step, elapsed = 0.25, 0
        whoSearchTicker = C_Timer.NewTicker(step, function(ticker)
            if not friendsFrame or not friendsFrame:IsShown() then
                whoSearchTicker = nil
                ticker:Cancel()
                return
            end
            elapsed = elapsed + step
            local count, total, firstName, lastName = WhoResultSnapshot()
            if count == 0 and total == 0 then whoSawCacheClear = true end
            local resultSetChanged = count ~= previousCount or total ~= previousTotal or firstName ~= previousFirst or lastName ~= previousLast
            local cappedResult = count == 50 and total == 50 and (canUseCurrentResults or whoSawCacheClear or resultSetChanged)
            local settledEmpty = count == 0 and total == 0 and elapsed >= 5
            if (resultSetChanged and count > 0) or cappedResult or settledEmpty then
                whoSearchTicker = nil
                ticker:Cancel()
                RefreshWhoResults()
            elseif elapsed >= 20 then
                whoSearchTicker = nil
                ticker:Cancel()
                if whoPanel and whoPanel:IsShown() and whoPendingQuery then
                    whoPanel.resultCount:SetText("No response yet. Press Enter to retry.")
                end
            end
        end)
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
    if ignorePanel then ignorePanel:Hide() end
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
    elseif page == "Ignore List" then
        if list then list:Hide() end
        if friendsFrame.pageMessage then friendsFrame.pageMessage:Hide() end
        BuildIgnorePanel()
        ignorePanel:Show()
        RefreshIgnoreList()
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
            if page == "Quick Join" and QuickJoinFrame_Update then QuickJoinFrame_Update() end
            StyleTextTree(panel)
            panel:Show()
        else
            if friendsFrame.pageMessage then friendsFrame.pageMessage:SetText(page .. " is unavailable."); friendsFrame.pageMessage:Show() end
        end
    end
    if friendsFrame.pageMessage and page ~= "Who" and page ~= "Raid" and page ~= "Ignore List" and (FRIEND_LIST_PAGES[page] or (NATIVE_PANELS[page] and _G[NATIVE_PANELS[page]])) then
        friendsFrame.pageMessage:Hide()
    end
    UpdateTabStyles()
    if page == "Contacts" or page == "Friends" or page == "Recent Allies" then RefreshList() end
end

