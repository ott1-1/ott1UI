-- ott1UI Friends: Groups module.
function CloseButton(parent)
    local close = CreateFrame("Button", nil, parent, "UIPanelCloseButton")
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() PlayClickSound(); parent:Hide() end)
    return close
end

function CreatePopup(name, width, height, title)
    local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    frame:SetSize(width, height)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    frame:SetPoint("CENTER")
    Backdrop(frame, { 0.05, 0.05, 0.05, 0.8 }, { 0, 0, 0, 1 })
    frame.title = CreateText(frame, title, 13, { 1, 1, 1 })
    frame.title:SetJustifyH("CENTER")
    frame.title:SetPoint("TOPLEFT", 20, -16)
    frame.title:SetPoint("TOPRIGHT", -20, -16)
    frame.title:SetHeight(24)
    CloseButton(frame)
    frame:Hide()
    return frame
end

function AssignFriend(friend, group)
    if not friend or not friend.key then
        if assignPopup then assignPopup:Hide() end
        return
    end
    if group == "Unassigned" then db.assignments[friend.key] = nil
    else db.assignments[friend.key] = group end
    assignPopup:Hide()
    RefreshList()
end

function OpenCreatePopup(friend)
    createPopup.friend = friend
    createPopup.editBox:SetText("")
    createPopup:Show()
    createPopup.editBox:SetFocus()
end

function CreateGroup(name, friend)
    name = strtrim(name or "")
    if name == "" or name == GROUP_FAVORITES or name == "Unassigned" then return end
    for _, group in ipairs(db.groups) do
        if group:lower() == name:lower() then
            createPopup:Hide()
            if friend then AssignFriend(friend, group) end
            return
        end
    end
    db.groups[#db.groups + 1] = name
    db.groupOrder[name] = #db.groups
    PlayClickSound()
    if friend and friend.key then db.assignments[friend.key] = name end
    createPopup:Hide()
    if assignPopup:IsShown() then
        assignPopup.friend = friend
        RefreshAssignPopup()
    end
    RefreshList()
end

RefreshAssignPopup = function()
    local popup = assignPopup
    for _, button in ipairs(popup.groupButtons or {}) do button:Hide() end
    popup.groupButtons = popup.groupButtons or {}
    local buttonIndex = 0
    local function AddChoice(label, group, y, isCreate)
        buttonIndex = buttonIndex + 1
        local button = popup.groupButtons[buttonIndex]
        if not button then
            button = CreateButton(popup, label, 408, 27)
            popup.groupButtons[buttonIndex] = button
            button:SetScript("OnClick", function(self)
                if self.isCreate then
                    local friend = popup.friend
                    popup:Hide()
                    OpenCreatePopup(friend)
                else
                    AssignFriend(popup.friend, self.group)
                end
            end)
        end
        button.isCreate = isCreate
        button.group = group
        button.label:SetText(label)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", popup, "TOPLEFT", 26, y)
        button:Show()
    end
    AddChoice("Create New Group", nil, -54, true)
    AddChoice(GROUP_FAVORITES, GROUP_FAVORITES, -86, false)
    for i, group in ipairs(db.groups) do AddChoice(group, group, -117 - ((i - 1) * 31), false) end
    AddChoice("Unassigned", "Unassigned", -117 - (#db.groups * 31), false)
    popup:SetHeight(151 + (#db.groups * 31))
end

function OpenAssignPopup(friend)
    if not friendsFrame then EnsureFriendsUI() end
    selectedFriend = friend or selectedFriend
    if not selectedFriend then return end
    assignPopup.friend = selectedFriend
    RefreshAssignPopup()
    assignPopup:Show()
end

function AddAssignMenuOption()
    if Menu and Menu.ModifyMenu and not _G.Ott1FriendsModernMenuHooked then
        _G.Ott1FriendsModernMenuHooked = true
        local tags = {
            "MENU_UNIT_BN_FRIEND", "MENU_UNIT_BN_FRIEND_OFFLINE",
            "MENU_UNIT_FRIEND", "MENU_UNIT_FRIEND_OFFLINE",
        }
        for _, tag in ipairs(tags) do
            Menu.ModifyMenu(tag, function(_, rootDescription, contextData)
                contextData = contextData or {}
                local accountInfo = contextData.accountInfo
                local gameInfo = accountInfo and accountInfo.gameAccountInfo
                local name = contextData.name or contextData.accountName or contextData.characterName
                    or (accountInfo and accountInfo.accountName) or (gameInfo and gameInfo.characterName)
                local server = contextData.server
                local accountID = contextData.bnetAccountID or contextData.bnetIDAccount or contextData.accountID
                    or (accountInfo and accountInfo.bnetAccountID)
                local friend
                if accountID then
                    local info = accountInfo or (C_BattleNet and C_BattleNet.GetAccountInfoByID and C_BattleNet.GetAccountInfoByID(accountID))
                    friend = {
                        key = StableBattleNetKey(info),
                        isBNet = true,
                        bnetAccountID = accountID,
                        name = name or (info and info.accountName),
                        accountName = info and info.accountName,
                        battleTag = info and info.battleTag,
                        online = info and info.isOnline,
                    }
                elseif name then
                    local source = friendSnapshot
                    if (not source or friendSnapshotDirty) and friendsFrame and friendsFrame:IsShown() then
                        source = GetFriendSnapshot()
                    end
                    if source then
                        local normalizedName = strlower(name)
                        for _, entry in ipairs(source) do
                            if entry.name and strlower(entry.name) == normalizedName
                                or entry.accountName and strlower(entry.accountName) == normalizedName then
                                friend = entry
                                break
                            end
                        end
                    end
                end
                if not friend and name then
                    friend = { key = FriendKey(name, server), name = name, online = true }
                end
                local function Assign()
                    if friend then OpenAssignPopup(friend) end
                end

                local inserted = false
                if rootDescription.EnumerateElementDescriptions and rootDescription.Insert and MenuUtil and MenuUtil.GetElementText then
                    for index, description in rootDescription:EnumerateElementDescriptions() do
                        local text = MenuUtil.GetElementText(description)
                        if type(text) == "string" and text:lower():find("favorites", 1, true) then
                            rootDescription:Insert(MenuUtil.CreateButton("Assign to Group", Assign), index)
                            inserted = true
                            break
                        end
                        if text == (OTHER_OPTIONS or "Other Options") or text == "Other Options" then
                            rootDescription:Insert(MenuUtil.CreateButton("Assign to Group", Assign), index + 1)
                            inserted = true
                            break
                        end
                    end
                end
                if not inserted then rootDescription:CreateButton("Assign to Group", Assign) end
            end)
        end
    end

    if not UnitPopupMenus or not UnitPopupButtons then return end
    if not UnitPopupButtons.OTT1_ASSIGN_FRIEND_GROUP then
        UnitPopupButtons.OTT1_ASSIGN_FRIEND_GROUP = { text = "Assign to Group", dist = 0 }
        local menus = { "FRIEND", "FRIEND_OFFLINE", "BN_FRIEND", "BN_FRIEND_OFFLINE" }
        for _, menuName in ipairs(menus) do
            local menu = UnitPopupMenus[menuName]
            if menu then
                local inserted = false
                for i, item in ipairs(menu) do
                    if item == "OTHER_SUBSECTION_TITLE" then
                        table.insert(menu, i + 1, "OTT1_ASSIGN_FRIEND_GROUP")
                        inserted = true
                        break
                    end
                end
                if not inserted then table.insert(menu, math.max(1, #menu), "OTT1_ASSIGN_FRIEND_GROUP") end
            end
        end
    end
    if UnitPopup_OnClick and not _G.Ott1FriendsPopupHooked then
        _G.Ott1FriendsPopupHooked = true
        hooksecurefunc("UnitPopup_OnClick", function(self)
            if self.value ~= "OTT1_ASSIGN_FRIEND_GROUP" then return end
            local dropdown = FriendsDropDown
            local friend
            if dropdown and dropdown.bnetIDAccount then
                local info = C_BattleNet.GetAccountInfoByID and C_BattleNet.GetAccountInfoByID(dropdown.bnetIDAccount)
                friend = {
                    key = StableBattleNetKey(info), isBNet = true, bnetAccountID = dropdown.bnetIDAccount,
                    name = info and info.accountName or dropdown.name,
                    online = info and info.gameAccountInfo and info.gameAccountInfo.isOnline,
                }
            elseif dropdown and dropdown.name then
                friend = { key = FriendKey(dropdown.name, dropdown.server), name = dropdown.name, online = true }
            end
            OpenAssignPopup(friend)
        end)
        if UnitPopup_ShowMenu then
            hooksecurefunc("UnitPopup_ShowMenu", function(a, b)
                local which = type(a) == "string" and a or b
                if which ~= "FRIEND" and which ~= "FRIEND_OFFLINE" and which ~= "BN_FRIEND" and which ~= "BN_FRIEND_OFFLINE" then return end
                if C_Timer and C_Timer.After then
                    C_Timer.After(0, function() StyleTextTree(_G.DropDownList1) end)
                else
                    StyleTextTree(_G.DropDownList1)
                end
            end)
        end
    end
end

function BuildPopups()
    assignPopup = CreatePopup("Ott1FriendsAssignPopup", 460, 180, "Assign to Group")
    createPopup = CreatePopup("Ott1FriendsCreatePopup", 400, 180, "Enter Name of New Group")
    createPopup.editBox = CreateFrame("EditBox", nil, createPopup, "InputBoxTemplate")
    createPopup.editBox:SetAutoFocus(false)
    createPopup.editBox:SetFont(FONT, 13, "THINOUTLINE")
    createPopup.editBox:SetTextColor(1, 1, 1)
    createPopup.editBox:SetJustifyH("LEFT")
    createPopup.editBox:SetTextInsets(8, 8, 0, 0)
    createPopup.editBox:SetPoint("TOPLEFT", 32, -60)
    createPopup.editBox:SetPoint("TOPRIGHT", -32, -60)
    createPopup.editBox:SetHeight(28)
    -- InputBoxTemplate has no SetBackdrop API; its middle texture is the input field.
    if createPopup.editBox.Middle then createPopup.editBox.Middle:SetColorTexture(0, 0, 0, 1) end
    if createPopup.editBox.Left then createPopup.editBox.Left:Hide() end
    if createPopup.editBox.Right then createPopup.editBox.Right:Hide() end
    createPopup.editBox:SetScript("OnEnterPressed", function(self)
        CreateGroup(self:GetText(), createPopup.friend)
        self:ClearFocus()
    end)
    createPopup.editBox:SetScript("OnEscapePressed", function(self) createPopup:Hide(); self:ClearFocus() end)
    createPopup:SetScript("OnHide", function() createPopup.editBox:ClearFocus() end)

    addFriendPopup = CreatePopup("Ott1FriendsAddPopup", 360, 170, "Add Friend")
    addFriendPopup.editBox = CreateFrame("EditBox", nil, addFriendPopup, "BackdropTemplate")
    addFriendPopup.editBox:SetSize(300, 28)
    addFriendPopup.editBox:SetPoint("TOP", addFriendPopup, "TOP", 0, -55)
    addFriendPopup.editBox:SetAutoFocus(false)
    addFriendPopup.editBox:SetFont(FONT, 13, "THINOUTLINE")
    addFriendPopup.editBox:SetTextColor(1, 1, 1)
    addFriendPopup.editBox:SetTextInsets(6, 6, 0, 0)
    Backdrop(addFriendPopup.editBox, { 0, 0, 0, 1 }, { 0.25, 0.25, 0.25, 1 })
    addFriendPopup.editBox:SetScript("OnEnterPressed", function(self)
        local name = strtrim(self:GetText() or "")
        if name ~= "" and C_FriendList and C_FriendList.AddFriend then C_FriendList.AddFriend(name) end
        addFriendPopup:Hide()
        self:ClearFocus()
    end)
    addFriendPopup.editBox:SetScript("OnEscapePressed", function(self) addFriendPopup:Hide(); self:ClearFocus() end)
    CreateButton(addFriendPopup, "Add Friend", 120, 24, function()
        addFriendPopup.editBox:GetScript("OnEnterPressed")(addFriendPopup.editBox)
    end):SetPoint("BOTTOM", addFriendPopup, "BOTTOM", 0, 18)
    addFriendPopup:SetScript("OnHide", function() addFriendPopup.editBox:ClearFocus() end)

    battleTagPopup = CreatePopup("Ott1FriendsBattleTagPopup", 360, 150, "Your BattleTag")
    battleTagPopup.message = CreateText(battleTagPopup, "Press Ctrl+C to copy", 13, { 0.7, 0.7, 0.7 })
    battleTagPopup.message:SetPoint("TOP", battleTagPopup, "TOP", 0, -45)
    battleTagPopup.editBox = CreateFrame("EditBox", nil, battleTagPopup, "BackdropTemplate")
    battleTagPopup.editBox:SetSize(300, 28)
    battleTagPopup.editBox:SetPoint("TOP", battleTagPopup, "TOP", 0, -72)
    battleTagPopup.editBox:SetAutoFocus(false)
    battleTagPopup.editBox:SetFont(FONT, 13, "THINOUTLINE")
    battleTagPopup.editBox:SetTextColor(1, 1, 1)
    battleTagPopup.editBox:SetTextInsets(6, 6, 0, 0)
    Backdrop(battleTagPopup.editBox, { 0, 0, 0, 1 }, { 0.25, 0.25, 0.25, 1 })
    battleTagPopup:SetScript("OnShow", function()
        local _, tag = OwnPresence()
        battleTagPopup.editBox:SetText(tag or "")
        battleTagPopup.editBox:SetFocus()
        battleTagPopup.editBox:HighlightText()
    end)
    battleTagPopup:SetScript("OnHide", function() battleTagPopup.editBox:ClearFocus() end)
    battleTagPopup.editBox:EnableKeyboard(true)
    battleTagPopup.editBox:SetScript("OnKeyDown", function(_, key)
        if key == "C" and IsControlKeyDown and IsControlKeyDown() then
            -- Let the EditBox's native Ctrl+C handler copy the selected BattleTag first.
            C_Timer.After(0, function() if battleTagPopup and battleTagPopup:IsShown() then battleTagPopup:Hide() end end)
        end
    end)

    deleteGroupPopup = CreatePopup("Ott1FriendsDeleteGroupPopup", 360, 150, "Delete Friend Group")
    deleteGroupPopup.message = CreateText(deleteGroupPopup, "", 13)
    deleteGroupPopup.message:SetPoint("TOPLEFT", 20, -48)
    deleteGroupPopup.message:SetPoint("TOPRIGHT", -20, -48)
    deleteGroupPopup.message:SetJustifyH("CENTER")
    CreateButton(deleteGroupPopup, "Delete Group", 130, 24, function()
        local group = deleteGroupPopup.groupName
        if group then
            for i = #db.groups, 1, -1 do if db.groups[i] == group then table.remove(db.groups, i) end end
            db.groupOrder[group], db.collapsed[group] = nil, nil
            for key, assigned in pairs(db.assignments) do if assigned == group then db.assignments[key] = nil end end
            deleteGroupPopup:Hide()
            RefreshList()
        end
    end):SetPoint("BOTTOMLEFT", deleteGroupPopup, "BOTTOMLEFT", 32, 18)
    CreateButton(deleteGroupPopup, "Cancel", 130, 24, function() deleteGroupPopup:Hide() end):SetPoint("BOTTOMRIGHT", deleteGroupPopup, "BOTTOMRIGHT", -32, 18)
    RefreshAssignPopup()
end

