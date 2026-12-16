-- ott1UI Friends: Ignore list. Blizzard no longer exposes IgnoreListFrame, so this page is our own.
ignorePanel = nil

function IgnoreNames()
    local names = {}
    local getNum = C_FriendList and C_FriendList.GetNumIgnores
    local getName = C_FriendList and C_FriendList.GetIgnoreName
    local count = getNum and getNum() or 0
    for index = 1, count do
        local name = getName and getName(index)
        if type(name) == "table" then name = name.name end
        if name and name ~= "" then names[#names + 1] = name end
    end
    table.sort(names, function(a, b) return strlower(a) < strlower(b) end)
    return names
end

function AddIgnoreName(name)
    name = strtrim(name or "")
    if name == "" or not C_FriendList or not C_FriendList.AddIgnore then return end
    C_FriendList.AddIgnore(name)
end

function RemoveIgnoreName(name)
    if name and name ~= "" and C_FriendList and C_FriendList.DelIgnore then
        C_FriendList.DelIgnore(name)
    end
end

function RefreshIgnoreList()
    if not ignorePanel or not ignorePanel:IsShown() then return end
    local names = IgnoreNames()
    ignorePanel.resultCount:SetText(#names == 0 and "No ignored players" or (#names .. " ignored"))
    for index, name in ipairs(names) do
        local row = ignorePanel.rows[index]
        if not row then
            row = CreateFrame("Button", nil, ignorePanel.resultsContent)
            row:SetHeight(ROW_HEIGHT)
            CreateLightweightRowVisuals(row)
            row.name = CreateText(row, "", 13)
            row.name:SetPoint("LEFT", row, "LEFT", 8, 0)
            row.name:SetJustifyH("LEFT")
            row.removeButton = CreateButton(row, "X", 18, 18, function(self)
                RemoveIgnoreName(self:GetParent().ignoreName)
                RefreshIgnoreList()
            end)
            row.removeButton.label:ClearAllPoints()
            row.removeButton.label:SetPoint("CENTER", row.removeButton, "CENTER", 1.5, 0.5)
            row.removeButton:SetPoint("RIGHT", row, "RIGHT", -3, 0)
            row:SetScript("OnEnter", function(self)
                SetRowBorderColor(self, ACCENT[1], ACCENT[2], ACCENT[3], 1)
            end)
            row:SetScript("OnLeave", function(self)
                SetRowBorderColor(self, 0, 0, 0, 1)
            end)
            ignorePanel.rows[index] = row
        end
        row.ignoreName = name
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", ignorePanel.resultsContent, "TOPLEFT", 0, -((index - 1) * ROW_HEIGHT))
        row:SetPoint("TOPRIGHT", ignorePanel.resultsContent, "TOPRIGHT", 0, -((index - 1) * ROW_HEIGHT))
        row.name:SetText(name)
        SetRowBackgroundColor(row, 0.10, 0.10, 0.10, 0.75)
        SetRowBorderColor(row, 0, 0, 0, 1)
        row:Show()
    end
    for index = #names + 1, #ignorePanel.rows do ignorePanel.rows[index]:Hide() end
    ignorePanel.resultsContent:SetHeight(math.max(#names * ROW_HEIGHT, 1))
end

function BuildIgnorePanel()
    if ignorePanel or not contentHost then return end
    ignorePanel = CreateFrame("Frame", nil, contentHost)
    ignorePanel:SetAllPoints(contentHost)

    ignorePanel.nameBox = CreateFrame("EditBox", nil, ignorePanel, "BackdropTemplate")
    ignorePanel.nameBox:SetPoint("TOPLEFT", ignorePanel, "TOPLEFT", 2, -2)
    ignorePanel.nameBox:SetSize(250, 26)
    ignorePanel.nameBox:SetAutoFocus(false)
    ignorePanel.nameBox:SetFont(FONT, 13, "THINOUTLINE")
    ignorePanel.nameBox:SetTextColor(1, 1, 1)
    ignorePanel.nameBox:SetTextInsets(7, 7, 0, 0)
    Backdrop(ignorePanel.nameBox, { 0, 0, 0, 1 }, { 0.25, 0.25, 0.25, 1 })
    ignorePanel.placeholder = CreateText(ignorePanel.nameBox, "Player name", 13, { 0.5, 0.5, 0.5 })
    ignorePanel.placeholder:SetPoint("LEFT", ignorePanel.nameBox, "LEFT", 7, 0)
    ignorePanel.nameBox:SetScript("OnTextChanged", function(self)
        ignorePanel.placeholder:SetShown((self:GetText() or "") == "")
    end)
    ignorePanel.nameBox:SetScript("OnEnterPressed", function(self)
        AddIgnoreName(self:GetText())
        self:SetText("")
        self:ClearFocus()
        RefreshIgnoreList()
    end)
    ignorePanel.nameBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    ignorePanel.addButton = CreateButton(ignorePanel, "Ignore", 90, 26, function()
        AddIgnoreName(ignorePanel.nameBox:GetText())
        ignorePanel.nameBox:SetText("")
        ignorePanel.nameBox:ClearFocus()
        RefreshIgnoreList()
    end)
    ignorePanel.addButton:SetPoint("LEFT", ignorePanel.nameBox, "RIGHT", 6, 0)
    ignorePanel.resultCount = CreateText(ignorePanel, "", 12, { 0.65, 0.65, 0.65 })
    ignorePanel.resultCount:SetPoint("TOPLEFT", ignorePanel, "TOPLEFT", 4, -35)

    ignorePanel.results = CreateFrame("ScrollFrame", nil, ignorePanel, "UIPanelScrollFrameTemplate")
    ShiftScrollBarRight(ignorePanel.results, 6)
    ignorePanel.results:SetPoint("TOPLEFT", ignorePanel, "TOPLEFT", 0, -54)
    ignorePanel.results:SetPoint("BOTTOMRIGHT", ignorePanel, "BOTTOMRIGHT", -24, 0)
    ignorePanel.resultsContent = CreateFrame("Frame", nil, ignorePanel.results)
    ignorePanel.resultsContent:SetSize(1, 1)
    ignorePanel.results:SetScript("OnSizeChanged", function(self, width)
        ignorePanel.resultsContent:SetWidth(math.max((width or 1) - 4, 1))
    end)
    ignorePanel.results:SetScrollChild(ignorePanel.resultsContent)
    ignorePanel.rows = {}
    ignorePanel:Hide()
end
