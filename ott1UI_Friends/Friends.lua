-- ott1UI Friends: friends window styling, custom groups, and sorted presentation.
local FONT = [[Interface\AddOns\ott1UI\Media\Fonts\Expressway.TTF]]
local ACCENT = { 0.247, 0.780, 0.922 }
local DARK = { 0.05, 0.05, 0.05, 0.9 }
local ROW_HEIGHT = 31
local GROUP_ROW_HEIGHT = 21
local FRAME_WIDTH, FRAME_HEIGHT = 401, 560
local GROUP_FAVORITES = "Favourites"
local RAID_ROLE_MEDIA = "Interface\\AddOns\\EllesmereUIRaidFrames\\Media\\"
local RAID_ROLE_TEXTURES = {
    TANK = RAID_ROLE_MEDIA .. "tank.png",
    HEALER = RAID_ROLE_MEDIA .. "healer.png",
    DAMAGER = RAID_ROLE_MEDIA .. "dps.png",
}
local FRIEND_LIST_PAGES = { Contacts = true, Friends = true, ["Recent Allies"] = true }
local NATIVE_PANELS = {
    ["Recruit a Friend"] = "RecruitAFriendFrame", Who = "WhoFrame",
    ["Quick Join"] = "QuickJoinFrame", ["Ignore List"] = "IgnoreListFrame",
}
local EXTERNAL_PANELS = { "RecentAlliesFrame", "RecruitAFriendFrame", "WhoFrame", "QuickJoinFrame", "IgnoreListFrame" }
local FRIEND_UPDATE_EVENTS = {
    FRIENDLIST_UPDATE = true, BN_FRIEND_INFO_CHANGED = true,
    BN_FRIEND_LIST_SIZE_CHANGED = true, BN_INFO_CHANGED = true,
    PLAYER_FLAGS_CHANGED = true, BN_CUSTOM_MESSAGE_CHANGED = true,
}
local FRIEND_GAME_NAMES = {
    [BNET_CLIENT_SC2 or "S2"] = "StarCraft II",
    [BNET_CLIENT_D3 or "D3"] = "Diablo III",
    [BNET_CLIENT_WTCG or "WTCG"] = "Hearthstone",
    [BNET_CLIENT_HEROES or "Hero"] = "Heroes of the Storm",
    [BNET_CLIENT_OVERWATCH or "Pro"] = "Overwatch",
}
local friendSortScratch = {}
local db
local list, listContent, assignPopup, createPopup, addFriendPopup, deleteGroupPopup, battleTagPopup, friendsFrame
local contentHost, currentPage = nil, "Contacts"
local raidPanel, raidScroll, raidContent, raidMessage, raidGroupCards, raidGroupCounts
local RefreshRaidRoster
local CanMoveRaidMembers, GetDropSubgroup, MoveRaidMember
local currentTopTab, currentBottomTab = "Friends", "Contacts"
local topTabButtons, bottomTabButtons = {}, {}
local selectedFriend
local RefreshAssignPopup
local RefreshList

ott1UIFriendsDB = ott1UIFriendsDB or {}
db = ott1UIFriendsDB
db.groups = db.groups or {}
db.assignments = db.assignments or {}
db.groupOrder = db.groupOrder or {}
db.collapsed = db.collapsed or {}
for i, group in ipairs(db.groups) do db.groupOrder[group] = db.groupOrder[group] or i end

local function ApplyFont(fontString)
    if fontString and fontString.SetFont then fontString:SetFont(FONT, 13, "THINOUTLINE") end
end

local function StyleTextTree(frame)
    if not frame or not frame.GetRegions then return end
    for _, region in ipairs({ frame:GetRegions() }) do
        if region and region.GetObjectType and region:GetObjectType() == "FontString" then ApplyFont(region) end
    end
    for _, child in ipairs({ frame:GetChildren() }) do StyleTextTree(child) end
end

local function Backdrop(frame, bg, border)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    frame:SetBackdropColor(unpack(bg))
    frame:SetBackdropBorderColor(unpack(border))
end

local function CreateLightweightRowVisuals(frame)
    frame.rowBackground = frame:CreateTexture(nil, "BACKGROUND")
    frame.rowBackground:SetAllPoints(frame)
    frame.rowBorder = {}
    for i = 1, 4 do
        local edge = frame:CreateTexture(nil, "OVERLAY")
        edge:SetColorTexture(0, 0, 0, 1)
        frame.rowBorder[i] = edge
    end
    frame.rowBorder[1]:SetPoint("TOPLEFT", frame, "TOPLEFT")
    frame.rowBorder[1]:SetPoint("TOPRIGHT", frame, "TOPRIGHT")
    frame.rowBorder[1]:SetHeight(1)
    frame.rowBorder[2]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT")
    frame.rowBorder[2]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
    frame.rowBorder[2]:SetHeight(1)
    frame.rowBorder[3]:SetPoint("TOPLEFT", frame, "TOPLEFT")
    frame.rowBorder[3]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT")
    frame.rowBorder[3]:SetWidth(1)
    frame.rowBorder[4]:SetPoint("TOPRIGHT", frame, "TOPRIGHT")
    frame.rowBorder[4]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
    frame.rowBorder[4]:SetWidth(1)
end

local function SetRowBorderColor(frame, r, g, b, a)
    for i = 1, 4 do frame.rowBorder[i]:SetColorTexture(r, g, b, a) end
end

local function PlayClickSound()
    if PlaySound then PlaySound(799) end -- BigWigs window close: SOUNDKIT.GS_TITLE_OPTION_EXIT
end

local function OwnPresence()
    local battleTag, accountID, isAFK, isDND
    if BNGetInfo then
        local _, tag, id, _, afk, dnd = BNGetInfo()
        battleTag, accountID, isAFK, isDND = tag, id, afk, dnd
    end
    local ownAccount = accountID and C_BattleNet and C_BattleNet.GetAccountInfoByID and C_BattleNet.GetAccountInfoByID(accountID)
    if ownAccount and (ownAccount.appearOffline or ownAccount.isAppearOffline) then return "Offline", battleTag end
    if isDND then return "DnD", battleTag end
    if isAFK then return "Away", battleTag end
    return "Online", battleTag
end

local STATUS_SHORT = { Online = "Online", Away = "Away", DnD = "DnD", Offline = "Offline" }

local function UpdateOwnStatusButton()
    if not friendsFrame or not friendsFrame.statusButton then return end
    local presence = OwnPresence()
    friendsFrame.statusButton.label:SetText(STATUS_SHORT[presence] or presence)
end

local STATUS_OPTIONS = { "Online", "Away", "DnD", "Offline" }
local STATUS_LABELS = { Online = "Online", Away = "Away", DnD = "Do Not Disturb", Offline = "Appear Offline" }

local function OwnFlags()
    local afk, dnd, offline = false, false, false
    local accountID
    if BNGetInfo then
        local _, _, id, _, isAFK, isDND = BNGetInfo()
        accountID, afk, dnd = id, isAFK and true or false, isDND and true or false
    end
    local account = accountID and C_BattleNet and C_BattleNet.GetAccountInfoByID and C_BattleNet.GetAccountInfoByID(accountID)
    if account and (account.appearOffline or account.isAppearOffline) then offline = true end
    return afk, dnd, offline
end

local function SetOwnPresence(status)
    local bn = C_BattleNet
    local function SetAFK(value) if bn and bn.SetAFK then bn.SetAFK(value) elseif BNSetAFK then BNSetAFK(value) end end
    local function SetDND(value) if bn and bn.SetDND then bn.SetDND(value) elseif BNSetDND then BNSetDND(value) end end
    local function SetOffline(value) if bn and bn.SetAppearOffline then bn.SetAppearOffline(value) end end
    -- Only turn off flags that are actually on: calling SetDND(false) / SetAFK(false)
    -- while the flag is already off can toggle it back on.
    local afk, dnd, offline = OwnFlags()
    if offline and status ~= "Offline" then SetOffline(false) end
    if afk and status ~= "Away" then SetAFK(false) end
    if dnd and status ~= "DnD" then SetDND(false) end
    if status == "Away" and not afk then SetAFK(true)
    elseif status == "DnD" and not dnd then SetDND(true)
    elseif status == "Offline" and not offline then SetOffline(true) end
end

local function CreateText(parent, text, size, color)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size or 13, "THINOUTLINE")
    fs:SetTextColor(unpack(color or { 1, 1, 1 }))
    fs:SetText(text or "")
    return fs
end

local function SetEllipsizedText(fontString, text)
    text = tostring(text or "")
    fontString:SetWordWrap(false)
    if fontString.SetNonSpaceWrap then fontString:SetNonSpaceWrap(false) end
    if fontString.SetMaxLines then fontString:SetMaxLines(1) end
    fontString:SetText(text)
    local width = fontString:GetWidth()
    if not width or width <= 0 or fontString:GetStringWidth() <= width then return end

    local characters, position = {}, 1
    while position <= #text do
        local byte = text:byte(position)
        local length = byte >= 0xF0 and 4 or byte >= 0xE0 and 3 or byte >= 0xC2 and 2 or 1
        characters[#characters + 1] = text:sub(position, position + length - 1)
        position = position + length
    end

    local low, high = 0, #characters
    while low < high do
        local middle = math.ceil((low + high) / 2)
        fontString:SetText(table.concat(characters, "", 1, middle) .. "...")
        if fontString:GetStringWidth() <= width then low = middle else high = middle - 1 end
    end
    fontString:SetText(table.concat(characters, "", 1, low) .. "...")
end

local function CreateButton(parent, text, width, height, onClick)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width, height or 26)
    Backdrop(button, { 0.12, 0.12, 0.12, 1 }, { 0, 0, 0, 1 })
    button.label = CreateText(button, text, 13)
    button.label:SetPoint("CENTER", button, "CENTER")
    button:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(ACCENT[1], ACCENT[2], ACCENT[3], 1) end)
    button:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0, 0, 0, 1) end)
    button:SetScript("OnClick", function(self, ...)
        if not self.suppressClickSound then PlayClickSound() end
        if onClick then return onClick(self, ...) end
    end)
    return button
end

local function FriendKey(name, server)
    local fullName = name or ""
    if server and server ~= "" then fullName = fullName .. "-" .. server end
    return "WOW:" .. fullName
end

local function IsBattleNetApp(clientProgram)
    return clientProgram == (BNET_CLIENT_APP or "BSAp") or clientProgram == "BSAp" or clientProgram == "App"
end

local function AddUniqueDetailPart(parts, value)
    if not value or value == "" then return end
    local normalized = strlower(value)
    for _, existing in ipairs(parts) do
        if strlower(existing):find(normalized, 1, true) then return end
    end
    parts[#parts + 1] = value
end

local function FriendInfoList()
    local entries = {}
    local numFriends = C_FriendList and C_FriendList.GetNumFriends and C_FriendList.GetNumFriends() or 0
    for i = 1, numFriends do
        local info = C_FriendList.GetFriendInfoByIndex(i)
        if info and info.name then
            entries[#entries + 1] = {
                key = FriendKey(info.name), name = info.name,
                note = info.notes or info.note,
                gameProgram = info.connected and (BNET_CLIENT_WOW or "WoW") or nil,
                realmName = info.realmName or info.realm or (info.connected and GetRealmName and GetRealmName()),
                zoneName = info.area,
                detail = not info.connected and "Offline" or (info.area or ""),
                online = info.connected, favorite = false, level = info.level,
                faction = info.faction or info.factionName, isWoW = true,
                wowProjectID = WOW_PROJECT_ID,
                inGame = info.connected,
                presenceIcon = not info.connected and FRIENDS_TEXTURE_OFFLINE
                    or info.status == "AFK" and FRIENDS_TEXTURE_AFK
                    or info.status == "DND" and FRIENDS_TEXTURE_DND or FRIENDS_TEXTURE_ONLINE,
            }
        end
    end

    if C_BattleNet and C_BattleNet.GetFriendAccountInfo and BNGetNumFriends then
        local total = BNGetNumFriends()
        for i = 1, total do
            local info = C_BattleNet.GetFriendAccountInfo(i)
            if info and info.bnetAccountID then
                local game = info.gameAccountInfo
                if C_BattleNet.GetFriendNumGameAccounts and C_BattleNet.GetFriendGameAccountInfo then
                    for gameIndex = 1, C_BattleNet.GetFriendNumGameAccounts(i) do
                        local candidate = C_BattleNet.GetFriendGameAccountInfo(i, gameIndex)
                        if candidate and candidate.isOnline and not IsBattleNetApp(candidate.clientProgram) then
                            game = candidate
                            break
                        end
                    end
                end
                local gamePlaying = game and game.isOnline and not IsBattleNetApp(game.clientProgram) or false
                local displayCharacter = gamePlaying and game.characterName and game.characterName ~= ""
                local name = displayCharacter and game.characterName or info.accountName
                local isAway = info.isAFK or (game and game.isGameAFK)
                local isDND = info.isDND or (game and game.isGameBusy)
                local online = (game and game.isOnline) or info.isOnline or isAway or isDND or false
                local accountStatus = not online and "Offline" or isDND and "DnD" or isAway and "Away" or "Online"
                local detail = accountStatus
                if gamePlaying then
                    -- Preserve every useful bit Blizzard provides for the active game.
                    local parts = {}
                    AddUniqueDetailPart(parts, game.richPresence)
                    AddUniqueDetailPart(parts, game.areaName)
                    AddUniqueDetailPart(parts, game.realmDisplayName or game.realmName)
                    detail = table.concat(parts, " - ")
                end
                local isWoW = game and game.clientProgram == (BNET_CLIENT_WOW or "WoW")
                local presenceIcon = FRIENDS_TEXTURE_OFFLINE
                if online then
                    if isDND then presenceIcon = FRIENDS_TEXTURE_DND
                    elseif isAway then presenceIcon = FRIENDS_TEXTURE_AFK
                    elseif game and IsBattleNetApp(game.clientProgram) then presenceIcon = "Interface\\ChatFrame\\UI-ChatIcon-ArmoryChat"
                    else presenceIcon = FRIENDS_TEXTURE_ONLINE end
                end
                entries[#entries + 1] = {
                    key = "BN:" .. tostring(info.bnetAccountID), name = name,
                    accountName = displayCharacter and info.accountName or nil,
                    bnetAccountName = info.accountName, battleTag = info.battleTag,
                    note = info.note,
                    detail = detail or "", accountStatus = accountStatus, online = online,
                    favorite = info.isFavorite, gameProgram = game and game.clientProgram,
                    realmName = game and (game.realmDisplayName or game.realmName),
                    zoneName = game and game.areaName,
                    inGame = gamePlaying, isWoW = isWoW and gamePlaying or false,
                    faction = isWoW and gamePlaying and game.factionName,
                    level = isWoW and gamePlaying and game.characterLevel, presenceIcon = presenceIcon,
                    wowProjectID = game and game.wowProjectID,
                }
            end
        end
    end
    return entries
end

local function UpdateFriendCount(friends)
    if not friendsFrame or not friendsFrame.friendCount then return end
    local onlineCount = 0
    for _, friend in ipairs(friends) do if friend.online then onlineCount = onlineCount + 1 end end
    friendsFrame.friendCount:SetText(onlineCount .. "/" .. #friends .. " Online")
end

local function WhisperFriend(friend)
    if not friend then return end
    PlayClickSound()
    if friend.key and friend.key:match("^BN:") then
        local target = friend.bnetAccountName or friend.battleTag or friend.accountName or friend.name
        if target and ChatFrame_SendSmartTell then ChatFrame_SendSmartTell(target)
        elseif target and ChatFrame_SendTell then ChatFrame_SendTell(target) end
    elseif friend.name and ChatFrame_SendTell then
        ChatFrame_SendTell(friend.name)
    end
end

local function FriendGameName(friend)
    local client = friend and friend.gameProgram
    if not client then return "Offline" end
    if client == (BNET_CLIENT_WOW or "WoW") then
        local project = friend.wowProjectID
        if project and ((WOW_PROJECT_CAMELOT and project == WOW_PROJECT_CAMELOT) or project == 18) then
            return "World of Warcraft: Forever"
        end
        if project and WOW_PROJECT_MAINLINE and project == WOW_PROJECT_MAINLINE then return "World of Warcraft (Retail)" end
        if project and WOW_PROJECT_CLASSIC and project == WOW_PROJECT_CLASSIC then return "World of Warcraft Classic" end
        if project then return "World of Warcraft (project " .. tostring(project) .. ")" end
        return "World of Warcraft (version unavailable)"
    elseif IsBattleNetApp(client) then return "Battle.net App" end
    if FRIEND_GAME_NAMES[client] then return FRIEND_GAME_NAMES[client] end
    if GetClientDisplayName then return GetClientDisplayName(client) or client end
    return client
end

local function ShowFriendTooltip(row, friend)
    if not friend or not GameTooltip or not friendsFrame then return end
    GameTooltip:SetOwner(row, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    GameTooltip:ClearLines()
    GameTooltip:SetPoint("TOPLEFT", friendsFrame, "TOPRIGHT", 1, row:GetTop() - friendsFrame:GetTop())
    GameTooltip:AddLine(friend.battleTag or friend.bnetAccountName or friend.accountName or friend.name or "", 1, 0.82, 0.05, true)
    GameTooltip:AddLine(friend.name or "", 1, 1, 1, true)
    GameTooltip:AddLine("Game: " .. FriendGameName(friend), 0.85, 0.85, 0.85, true)
    GameTooltip:AddLine("Realm: " .. (friend.realmName or "Unknown"), 0.85, 0.85, 0.85, true)
    GameTooltip:AddLine("Zone: " .. (friend.zoneName or (friend.online and "Unknown" or "Offline")), 0.85, 0.85, 0.85, true)
    if friend.note and friend.note ~= "" then GameTooltip:AddLine("Note: " .. friend.note, 0.65, 0.8, 1, true) end
    GameTooltip:Show()
end

local function RecentAllyInfoList()
    local entries = {}
    if not C_RecentAllies or not C_RecentAllies.GetRecentAllies then return entries end
    if C_RecentAllies.IsRecentAllyDataReady and not C_RecentAllies.IsRecentAllyDataReady() then return entries end
    for _, recent in ipairs(C_RecentAllies.GetRecentAllies() or {}) do
        local character = recent.characterData or {}
        local state = recent.stateData or {}
        local interaction = recent.interactionData and recent.interactionData.interactions
        local lastAction = interaction and interaction[1] and interaction[1].description
        entries[#entries + 1] = {
            key = "RA:" .. tostring(character.guid or character.fullName or character.name),
            name = character.fullName or character.name or recent.name or "",
            detail = state.currentLocation or lastAction or "Recent Ally",
            online = state.isOnline, level = character.level, favorite = false,
            isWoW = true, faction = character.factionName,
            presenceIcon = state.isDND and FRIENDS_TEXTURE_DND or state.isAFK and FRIENDS_TEXTURE_AFK
                or state.isOnline and FRIENDS_TEXTURE_ONLINE or FRIENDS_TEXTURE_OFFLINE,
        }
    end
    return entries
end

local function GroupFor(key)
    return db.assignments[key]
end

local function ShiftScrollBarRight(scrollFrame, amount)
    local scrollBar = scrollFrame and scrollFrame.ScrollBar
    if not scrollBar then return end
    local anchors = {}
    for index = 1, scrollBar:GetNumPoints() do
        local point, relativeTo, relativePoint, x, y = scrollBar:GetPoint(index)
        anchors[index] = { point, relativeTo, relativePoint, (x or 0) + amount, y or 0 }
    end
    scrollBar:ClearAllPoints()
    for _, anchor in ipairs(anchors) do
        scrollBar:SetPoint(anchor[1], anchor[2], anchor[3], anchor[4], anchor[5])
    end
end

local function CreateScrollList(parent)
    list = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    ShiftScrollBarRight(list, 6)
    list:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    list:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -26, 0)
    listContent = CreateFrame("Frame", nil, list)
    listContent:SetSize(1, 1)
    list:SetScrollChild(listContent)
    list.rows = {}
    list:SetScript("OnVerticalScroll", function(self, offset) ScrollFrame_OnVerticalScroll(self, offset, GROUP_ROW_HEIGHT) end)
end

local function CreateFriendRow(index)
    local row = CreateFrame("Button", nil, listContent)
    row:SetHeight(ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 0, -((index - 1) * ROW_HEIGHT))
    row:SetPoint("TOPRIGHT", listContent, "TOPRIGHT", 0, -((index - 1) * ROW_HEIGHT))
    CreateLightweightRowVisuals(row)
    row.name = CreateText(row, "", 13)
    row.name:SetPoint("LEFT", 8, 0)
    row.name:SetJustifyH("LEFT")
    row.detail = CreateText(row, "", 13, { 0.68, 0.68, 0.68 })
    row.detail:SetPoint("RIGHT", -8, 0)
    row.deleteButton = CreateButton(row, "X", 18, 18, function()
        local header = row.groupHeader
        if header and deleteGroupPopup then
            deleteGroupPopup.groupName = header
            deleteGroupPopup.message:SetText("Delete group '" .. header .. "' and unassign its friends?")
            deleteGroupPopup:Show()
        end
    end)
    row.deleteButton.label:ClearAllPoints()
    row.deleteButton.label:SetPoint("CENTER", row.deleteButton, "CENTER", 1.5, 1)
    row.deleteButton.label:SetJustifyH("CENTER")
    row.deleteButton.label:SetJustifyV("MIDDLE")
    row.deleteButton:SetPoint("RIGHT", row, "RIGHT", -3, 0)
    row.deleteButton:Hide()
    row.presence = row:CreateTexture(nil, "ARTWORK")
    row.presence:SetSize(14, 14)
    row.presence:SetPoint("LEFT", row, "LEFT", 5, 0)
    row.accountName = CreateText(row, "", 13, { 0.247, 0.780, 0.922 })
    row.accountName:SetJustifyH("LEFT")
    row.level = CreateText(row, "", 13, { 0.8, 0.8, 0.8 })
    row.level:SetWidth(34)
    row.level:SetJustifyH("RIGHT")
    row.groupToggle = CreateFrame("Button", nil, row, "BackdropTemplate")
    row.groupToggle:SetSize(15, 15)
    row.groupToggle:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 3, 3)
    Backdrop(row.groupToggle, { 0.12, 0.06, 0.02, 1 }, ACCENT)
    row.groupToggle.label = CreateText(row.groupToggle, "+", 13, { 1, 0.75, 0.05 })
    row.groupToggle.label:SetPoint("CENTER", row.groupToggle, "CENTER", 0.5, 0.5)
    row.groupToggle.label:SetJustifyH("CENTER")
    row.groupToggle.label:SetJustifyV("MIDDLE")
    row.groupToggle:SetScript("OnClick", function(self)
        local headerName = self:GetParent().groupHeader
        if headerName then
            PlayClickSound()
            db.collapsed[headerName] = not db.collapsed[headerName]
            RefreshList()
        end
    end)
    row:SetScript("OnEnter", function(self)
        if not self.groupHeader then SetRowBorderColor(self, ACCENT[1], ACCENT[2], ACCENT[3], 1) end
        if self.friend then ShowFriendTooltip(self, self.friend) end
    end)
    row:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
        if self.groupHeader then SetRowBorderColor(self, 0, 0, 0, 0)
        else SetRowBorderColor(self, 0, 0, 0, 1) end
    end)
    row:SetScript("OnClick", function(self, mouseButton)
        if self.groupHeader then
            if self.groupHeader == "Recent Allies" then return end
            if mouseButton == "RightButton" and deleteGroupPopup then
                deleteGroupPopup.groupName = self.groupHeader
                deleteGroupPopup.message:SetText("Delete group '" .. self.groupHeader .. "' and unassign its friends?")
                deleteGroupPopup:Show()
                return
            end
            PlayClickSound()
            db.collapsed[self.groupHeader] = not db.collapsed[self.groupHeader]
            RefreshList()
            return
        end
        local friend = self.friend
        if not friend then return end
        if mouseButton ~= "RightButton" then return end
        selectedFriend = friend
        PlayClickSound()
        if friend.key:match("^BN:") then
            local id = tonumber(friend.key:sub(4))
            if FriendsFrame_ShowBNDropdown then FriendsFrame_ShowBNDropdown(friend.name, friend.online, nil, nil, nil, true, id) end
        else
            if FriendsFrame_ShowDropdown then FriendsFrame_ShowDropdown(friend.name, friend.online, nil, nil, nil, true) end
        end
    end)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    return row
end

local function SortFriendNames(a, b)
    local aName = string.lower(tostring(a.battleTag or a.bnetAccountName or a.accountName or a.name or ""))
    local bName = string.lower(tostring(b.battleTag or b.bnetAccountName or b.accountName or b.name or ""))
    if aName ~= bName then return aName < bName end
    return tostring(a.key or "") < tostring(b.key or "")
end

local function AppendSortedFriendBuckets(groupFriends, ordered)
    for category = 1, 3 do
        for i = #friendSortScratch, 1, -1 do friendSortScratch[i] = nil end
        for _, friend in ipairs(groupFriends) do
            local friendCategory = friend.inGame and 1 or friend.online and 2 or 3
            if friendCategory == category then
                friendSortScratch[#friendSortScratch + 1] = friend
            end
        end
        table.sort(friendSortScratch, SortFriendNames)
        for _, friend in ipairs(friendSortScratch) do ordered[#ordered + 1] = friend end
    end
end

local function SortGroupNames(a, b)
    return string.lower(a) < string.lower(b)
end

RefreshList = function()
    if not list or not db or not FRIEND_LIST_PAGES[currentPage] then return end
    if friendsFrame and not friendsFrame:IsShown() then return end
    UpdateOwnStatusButton()
    local friends = currentPage == "Recent Allies" and RecentAllyInfoList() or FriendInfoList()
    local summaryFriends = currentPage == "Recent Allies" and FriendInfoList() or friends
    UpdateFriendCount(summaryFriends)
    local searchText = friendsFrame and friendsFrame.searchBox and strlower(strtrim(friendsFrame.searchBox:GetText() or "")) or ""
    if searchText ~= "" then
        for i = #friends, 1, -1 do
            local friend = friends[i]
            local haystack = strlower((friend.battleTag or "") .. " " .. (friend.accountName or "") .. " " .. (friend.name or ""))
            if not haystack:find(searchText, 1, true) then table.remove(friends, i) end
        end
    end
    local buckets = { [GROUP_FAVORITES] = {} }
    local groupNames = {}
    for _, group in ipairs(db.groups) do
        if group ~= GROUP_FAVORITES then
            buckets[group] = {}
            groupNames[#groupNames + 1] = group
        end
    end
    table.sort(groupNames, SortGroupNames)
    buckets.Unassigned = {}

    for _, friend in ipairs(friends) do
        local target = friend.favorite and GROUP_FAVORITES or GroupFor(friend.key)
        local bucket = buckets[target] or buckets.Unassigned
        bucket[#bucket + 1] = friend
    end

    local ordered = {}
    local function AddGroup(name)
        local groupFriends = buckets[name] or {}
        if searchText ~= "" and #groupFriends == 0 then return end
        ordered[#ordered + 1] = { header = name }
        if db.collapsed[name] then return end
        AppendSortedFriendBuckets(groupFriends, ordered)
    end
    if currentPage == "Recent Allies" then
        buckets["Recent Allies"] = friends
        ordered[#ordered + 1] = { header = "Recent Allies" }
        AppendSortedFriendBuckets(friends, ordered)
    else
        AddGroup(GROUP_FAVORITES)
        for _, group in ipairs(groupNames) do AddGroup(group) end
        AddGroup("Unassigned")
    end

    local offsetY = 0
    for i, entry in ipairs(ordered) do
        local row = list.rows[i] or CreateFriendRow(i)
        list.rows[i] = row
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", listContent, "TOPLEFT", 0, -offsetY)
        row:SetPoint("TOPRIGHT", listContent, "TOPRIGHT", 0, -offsetY)
        local rowHeight = entry.header and GROUP_ROW_HEIGHT or ROW_HEIGHT
        row:SetHeight(rowHeight)
        if entry.header then
            row.friend = nil
            row.groupHeader = entry.header
            local label = entry.header
            if label == GROUP_FAVORITES then label = "Favorites" elseif label == "Unassigned" then label = "No Group" end
            row.name:ClearAllPoints()
            row.name:SetPoint("LEFT", row, "LEFT", 23, 0)
            row.name:SetText("[" .. label .. "]")
            row.name:SetTextColor(1, 0.82, 0.05)
            row.detail:SetText(db.collapsed[entry.header] and "+" or "−")
            row.groupToggle.label:SetText(db.collapsed[entry.header] and "+" or "-")
            row.groupToggle.label:ClearAllPoints()
            row.groupToggle.label:SetPoint("CENTER", row.groupToggle, "CENTER", 0.5, db.collapsed[entry.header] and 0.5 or 1.5)
            row.groupToggle:SetShown(entry.header ~= "Recent Allies")
            row.presence:Hide(); row.accountName:Hide(); row.level:Hide()
            local total, online = #buckets[entry.header], 0
            for _, member in ipairs(buckets[entry.header]) do if member.online then online = online + 1 end end
            row.detail:SetText(online .. "/" .. total)
            row.detail:SetTextColor(1, 0.82, 0.05)
            row.detail:SetWidth(60)
            row.detail:SetJustifyH("RIGHT")
            row.deleteButton:SetShown(entry.header ~= GROUP_FAVORITES and entry.header ~= "Unassigned" and entry.header ~= "Recent Allies")
            row.detail:ClearAllPoints()
            row.detail:SetPoint("RIGHT", row, "RIGHT", -25, 0)
            row:Enable()
            row.rowBackground:SetColorTexture(0, 0, 0, 0)
            SetRowBorderColor(row, 0, 0, 0, 0)
        else
            row.friend = entry
            row.groupHeader = nil
            row.deleteButton:Hide()
            row.name:SetText(entry.name)
            row.name:ClearAllPoints()
            row.name:SetPoint("LEFT", row, "LEFT", 8, 0)
            row.name:SetTextColor(1, 1, 1)
            row.groupToggle:Hide()
            row.detail:ClearAllPoints()
            row.detail:SetPoint("RIGHT", row, "RIGHT", -8, 0)
            row.presence:SetTexture(entry.presenceIcon or (entry.online and FRIENDS_TEXTURE_ONLINE or FRIENDS_TEXTURE_OFFLINE))
            row.presence:Show()
            if entry.accountName then
                row.accountName:SetText(entry.accountName)
                row.accountName:ClearAllPoints()
                row.accountName:SetPoint("LEFT", row.presence, "RIGHT", 4, 0)
                row.accountName:SetWidth(70)
                row.accountName:Show()
                row.name:ClearAllPoints()
                row.name:SetPoint("LEFT", row.accountName, "RIGHT", 5, 0)
                row.name:SetWidth(80)
            else
                row.accountName:Hide()
                row.name:ClearAllPoints()
                row.name:SetPoint("LEFT", row.presence, "RIGHT", 4, 0)
                row.name:SetWidth(200)
            end
            if entry.isWoW and entry.level then
                row.level:SetText(tostring(entry.level))
                row.level:ClearAllPoints()
                row.level:SetPoint("RIGHT", row.detail, "LEFT", -4, 0)
                row.level:Show()
            else
                row.level:Hide()
            end
            if entry.isWoW and entry.faction == "Horde" then
                row.name:SetTextColor(1, 0.2, 0.2)
            elseif entry.isWoW and entry.faction == "Alliance" then
                row.name:SetTextColor(0.3, 0.55, 1)
            end
            row.detail:SetWidth(120)
            row.detail:SetJustifyH("RIGHT")
            SetEllipsizedText(row.detail, entry.detail or "")
            if entry.online then row.detail:SetTextColor(1, 0.82, 0.05)
            else
                row.detail:SetTextColor(0.60, 0.60, 0.60)
                row.name:SetTextColor(0.60, 0.60, 0.60)
            end
            if not entry.online and entry.accountName then row.accountName:SetTextColor(0.60, 0.60, 0.60)
            else row.accountName:SetTextColor(0.247, 0.780, 0.922) end
            row:Enable()
            row.rowBackground:SetColorTexture(0.10, 0.10, 0.10, 0.75)
        end
        row:Show()
        offsetY = offsetY + rowHeight
    end
    for i = #ordered + 1, #list.rows do list.rows[i]:Hide() end

    listContent:SetHeight(math.max(offsetY, 1))
    listContent:SetWidth(list:GetWidth())
end

local function CloseButton(parent)
    local close = CreateFrame("Button", nil, parent, "UIPanelCloseButton")
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() PlayClickSound(); parent:Hide() end)
    return close
end

local function CreatePopup(name, width, height, title)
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

local function AssignFriend(friend, group)
    if group == "Unassigned" then db.assignments[friend.key] = nil
    else db.assignments[friend.key] = group end
    assignPopup:Hide()
    RefreshList()
end

local function OpenCreatePopup(friend)
    createPopup.friend = friend
    createPopup.editBox:SetText("")
    createPopup:Show()
    createPopup.editBox:SetFocus()
end

local function CreateGroup(name, friend)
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
    if friend then db.assignments[friend.key] = name end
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

local function OpenAssignPopup(friend)
    selectedFriend = friend or selectedFriend
    if not selectedFriend then return end
    assignPopup.friend = selectedFriend
    RefreshAssignPopup()
    assignPopup:Show()
end

local function AddAssignMenuOption()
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
                        key = "BN:" .. tostring(accountID),
                        name = name or (info and info.accountName),
                        accountName = info and info.accountName,
                        battleTag = info and info.battleTag,
                        online = info and info.isOnline,
                    }
                elseif name then
                    local normalizedName = strlower(name)
                    for _, entry in ipairs(FriendInfoList()) do
                        if entry.name and strlower(entry.name) == normalizedName
                            or entry.accountName and strlower(entry.accountName) == normalizedName then
                            friend = entry
                            break
                        end
                    end
                end
                if not friend and name then
                    friend = { key = accountID and ("BN:" .. tostring(accountID)) or FriendKey(name, server), name = name, online = true }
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
                friend = { key = "BN:" .. tostring(dropdown.bnetIDAccount), name = info and info.accountName or dropdown.name, online = info and info.gameAccountInfo and info.gameAccountInfo.isOnline }
            elseif dropdown and dropdown.name then
                friend = { key = FriendKey(dropdown.name, dropdown.server), name = dropdown.name, online = true }
            end
            OpenAssignPopup(friend)
        end)
        if UnitPopup_ShowMenu then
            hooksecurefunc("UnitPopup_ShowMenu", function()
                if C_Timer and C_Timer.After then
                    C_Timer.After(0, function() StyleTextTree(_G.DropDownList1) end)
                else
                    StyleTextTree(_G.DropDownList1)
                end
            end)
        end
    end
end

local function BuildPopups()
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

local function TabFont(tab)
    return tab and (tab.Text or (tab.GetFontString and tab:GetFontString()))
end

local function StyleTabColors(tabs, selectedIndex)
    for i, tab in ipairs(tabs) do
        tab:SetScale(1)
        local text = TabFont(tab)
        ApplyFont(text)
        if text then
            if i == selectedIndex then text:SetTextColor(1, 1, 1)
            else text:SetTextColor(0.55, 0.55, 0.55) end
        end
    end
end

local function CreateReplacementTab(parent, text, width, height, onClick)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width, height)
    Backdrop(button, { 0.02, 0.02, 0.02, 1 }, { 0.18, 0.18, 0.18, 1 })
    button.label = CreateText(button, text or "", 13, { 0.55, 0.55, 0.55 })
    button.label:SetPoint("CENTER", button, "CENTER")
    button:SetScript("OnClick", onClick)
    return button
end

local function RemoveTabHighlights(tab)
    if not tab then return end
    if tab.LeftHighlight then tab.LeftHighlight:Hide() end
    if tab.RightHighlight then tab.RightHighlight:Hide() end
end

local function StyleTabSystem(header)
    local system = header and header.TabSystem
    if not system or not system.tabs then return end
    local tabs = system.tabs
    system.spacing, system.layoutSpacing = 1, 1
    local left, top = system:GetLeft(), system:GetTop()
    if not left or not top then
        local _, relativeTo, _, x, y = system:GetPoint(1)
        left, top = (relativeTo and relativeTo:GetLeft() or header:GetLeft() or 0) + (x or 0), (relativeTo and relativeTo:GetTop() or header:GetTop() or 0) + (y or 0)
    end
    local width = math.max(1, ((FRIEND_TABS_MAX_WIDTH or 280) - (#tabs - 1)) / #tabs)
    local height = system:GetHeight() > 0 and system:GetHeight() or 24
    header._ott1HeaderReplacementTabs = header._ott1HeaderReplacementTabs or {}
    for i, tab in ipairs(tabs) do
        local nativeTab = tab
        local tabID = nativeTab:GetTabID()
        RemoveTabHighlights(nativeTab)
        nativeTab:Hide()
        local replacement = header._ott1HeaderReplacementTabs[i]
        if not replacement then
            replacement = CreateReplacementTab(header, nativeTab.Text and nativeTab.Text:GetText() or nativeTab:GetText(), width, height, function()
                system:SetTab(tabID, true)
                StyleTabSystem(header)
            end)
            header._ott1HeaderReplacementTabs[i] = replacement
        end
        replacement.label:SetText(nativeTab.Text and nativeTab.Text:GetText() or nativeTab:GetText() or "")
        replacement:SetSize(width, height)
        replacement:ClearAllPoints()
        replacement:SetPoint("TOPLEFT", header, "TOPLEFT", left - (header:GetLeft() or 0) - 16 + (i - 1) * (width + 1), top - (header:GetTop() or 0))
        if nativeTab:IsSelected() or system.selectedTabID == tabID then
            replacement.label:SetTextColor(1, 1, 1)
            replacement:SetBackdropBorderColor(0.8, 0.8, 0.8, 1)
        else
            replacement.label:SetTextColor(0.55, 0.55, 0.55)
            replacement:SetBackdropBorderColor(0.18, 0.18, 0.18, 1)
        end
        replacement:Show()
    end
end

local function LayoutHeaderTabs(frame)
    local header = _G.FriendsTabHeader
    if not header then return end
    if header.TabSystem then
        StyleTabSystem(header)
        return
    end
    local tabs = {}
    local tabCount = math.min(header.numTabs or 8, 8)
    for i = 1, tabCount do
        local tab = _G["FriendsTabHeaderTab" .. i]
        if tab then tabs[#tabs + 1] = tab end
    end
    if #tabs == 0 then return end

    if not tabs[1]._ott1HeaderAnchor then
        local point, relativeTo, relativePoint, x, y = tabs[1]:GetPoint(1)
        tabs[1]._ott1HeaderAnchor = { point, relativeTo, relativePoint, x or 0, y or 0 }
    end
    local anchor = tabs[1]._ott1HeaderAnchor
    tabs[1]:ClearAllPoints()
    if anchor[1] then
        tabs[1]:SetPoint(anchor[1], anchor[2] or header, anchor[3] or anchor[1], anchor[4] - 16, anchor[5])
    else
        tabs[1]:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -64)
    end
    for i = 2, #tabs do
        tabs[i]:ClearAllPoints()
        tabs[i]:SetPoint("LEFT", tabs[i - 1], "RIGHT", 1, 0)
    end
    local width = math.max(1, ((FRIEND_TABS_MAX_WIDTH or 280) - (#tabs - 1)) / #tabs)
    if not header._ott1HeaderTabHeight then
        local maxHeight = 0
        for _, tab in ipairs(tabs) do maxHeight = math.max(maxHeight, tab:GetHeight() or 0) end
        header._ott1HeaderTabHeight = maxHeight > 0 and maxHeight or 24
    end
    for _, tab in ipairs(tabs) do tab:SetSize(width, header._ott1HeaderTabHeight) end
    StyleTabColors(tabs, header.selectedTab or 1)
end

local function StyleBottomTabs(frame)
    local tabs = {}
    for i = 1, 8 do
        local tab = _G["FriendsFrameTab" .. i]
        if tab then tabs[#tabs + 1] = tab; RemoveTabHighlights(tab); tab:Hide() end
    end
    if not frame._ott1BottomTabWidth then
        local maxWidth, maxHeight = 0, 0
        for _, tab in ipairs(tabs) do
            maxWidth = math.max(maxWidth, tab:GetWidth() or 0)
            maxHeight = math.max(maxHeight, tab:GetHeight() or 0)
        end
        frame._ott1BottomTabWidth = maxWidth > 0 and maxWidth or 90
        frame._ott1BottomTabHeight = maxHeight > 0 and maxHeight or 24
    end
    frame._ott1ReplacementTabs = frame._ott1ReplacementTabs or {}
    local selected = frame.selectedTab or (PanelTemplates_GetSelectedTab and PanelTemplates_GetSelectedTab(frame)) or 1
    for i, native in ipairs(tabs) do
        local replacement = frame._ott1ReplacementTabs[i]
        if not replacement then
            local nativeTab = native
            replacement = CreateReplacementTab(frame, TabFont(nativeTab) and TabFont(nativeTab):GetText() or "", frame._ott1BottomTabWidth, frame._ott1BottomTabHeight, function()
                local click = nativeTab:GetScript("OnClick")
                if click then click(nativeTab, "LeftButton")
                elseif PanelTemplates_TabOnClick then PanelTemplates_TabOnClick(nativeTab) end
                if C_Timer and C_Timer.After then C_Timer.After(0, function() StyleBottomTabs(frame) end) end
            end)
            frame._ott1ReplacementTabs[i] = replacement
        end
        replacement.label:SetText(TabFont(native) and TabFont(native):GetText() or "")
        replacement:ClearAllPoints()
        if i == 1 then replacement:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -1, -31)
        else replacement:SetPoint("LEFT", frame._ott1ReplacementTabs[i - 1], "RIGHT", 1, 0) end
        if i == selected then replacement.label:SetTextColor(1, 1, 1) else replacement.label:SetTextColor(0.55, 0.55, 0.55) end
        replacement:Show()
    end
end

local function StyleBattleNetFrame()
    local panel = _G.FriendsFrameBattlenetFrame
    if not panel or not friendsFrame or panel._ott1BattleNetStyled then return end
    panel._ott1BattleNetStyled = true
    panel:SetParent(friendsFrame)
    panel:ClearAllPoints()
    panel:SetSize(120, 24)
    panel:SetPoint("TOPLEFT", friendsFrame, "TOPLEFT", 12, -82)
    panel:SetHeight(24)
    panel:SetFrameLevel(friendsFrame:GetFrameLevel() + 2)
    for _, region in ipairs({ panel:GetRegions() }) do
        if region and region.GetObjectType and region:GetObjectType() == "Texture" then region:Hide() end
    end
    local texture = panel:CreateTexture(nil, "BACKGROUND", nil, -8)
    texture:SetAllPoints(panel)
    texture:SetColorTexture(37 / 255, 65 / 255, 110 / 255, 1)
    texture:SetAlpha(1)
    texture:SetBlendMode("BLEND")
    panel._ott1BlueBackground = texture
    local border = {}
    for i = 1, 4 do
        border[i] = panel:CreateTexture(nil, "OVERLAY")
        border[i]:SetColorTexture(0, 0, 0, 1)
    end
    border[1]:SetPoint("TOPLEFT"); border[1]:SetPoint("TOPRIGHT"); border[1]:SetHeight(1)
    border[2]:SetPoint("BOTTOMLEFT"); border[2]:SetPoint("BOTTOMRIGHT"); border[2]:SetHeight(1)
    border[3]:SetPoint("TOPLEFT"); border[3]:SetPoint("BOTTOMLEFT"); border[3]:SetWidth(1)
    border[4]:SetPoint("TOPRIGHT"); border[4]:SetPoint("BOTTOMRIGHT"); border[4]:SetWidth(1)
    panel._ott1BorderLines = border
    if not panel._ott1CopyBattleTagButton then
        local copyButton = CreateFrame("Button", nil, panel)
        copyButton:SetAllPoints(panel)
        copyButton:SetFrameLevel(panel:GetFrameLevel() + 5)
        copyButton:RegisterForClicks("LeftButtonUp")
        copyButton:SetScript("OnClick", function()
            PlayClickSound()
            if battleTagPopup then battleTagPopup:Show() end
        end)
        panel._ott1CopyBattleTagButton = copyButton
    end
    local contactsMenuButton = panel.ContactsMenuButton or _G.FriendsFrameBattlenetFrameContactsMenuButton
    if contactsMenuButton then
        if not contactsMenuButton._ott1HiddenHook then
            contactsMenuButton._ott1HiddenHook = true
            contactsMenuButton:HookScript("OnShow", function(self) self:Hide() end)
        end
        contactsMenuButton:Hide()
    end
    panel:Show()
    StyleTextTree(panel)
end

local function UpdateTabStyles()
    for _, button in ipairs(topTabButtons) do
        local selected = button.tabName == currentTopTab
        button.label:SetTextColor(selected and 1 or 0.55, selected and 1 or 0.55, selected and 1 or 0.55)
        button:SetBackdropBorderColor(0, 0, 0, 1)
    end
    for _, button in ipairs(bottomTabButtons) do
        local selected = button.tabName == currentBottomTab
        button.label:SetTextColor(selected and 1 or 0.55, selected and 1 or 0.55, selected and 1 or 0.55)
        button:SetBackdropBorderColor(0, 0, 0, 1)
    end
end

local function BuildRaidRosterPanel()
    if raidPanel or not contentHost then return end
    raidPanel = CreateFrame("Frame", nil, contentHost)
    raidPanel:SetAllPoints(contentHost)
    raidPanel:SetFrameLevel(contentHost:GetFrameLevel() + 2)

    raidScroll = CreateFrame("ScrollFrame", nil, raidPanel, "UIPanelScrollFrameTemplate")
    ShiftScrollBarRight(raidScroll, 6)
    raidScroll:SetPoint("TOPLEFT", raidPanel, "TOPLEFT", 0, 0)
    raidScroll:SetPoint("BOTTOMRIGHT", raidPanel, "BOTTOMRIGHT", -26, 0)
    raidContent = CreateFrame("Frame", nil, raidScroll)
    raidContent:SetSize(1, 1)
    raidScroll:SetScrollChild(raidContent)
    raidScroll:SetScript("OnSizeChanged", function(self, width)
        raidContent:SetWidth(math.max(1, width - 4))
        if raidPanel:IsShown() and RefreshRaidRoster then RefreshRaidRoster() end
    end)
    raidScroll:SetScript("OnVerticalScroll", function(self, offset)
        if ScrollFrame_OnVerticalScroll then ScrollFrame_OnVerticalScroll(self, offset, GROUP_ROW_HEIGHT) end
    end)
    raidGroupCards, raidGroupCounts = {}, {}

    CanMoveRaidMembers = function()
        if InCombatLockdown and InCombatLockdown() then
            if UIErrorsFrame then UIErrorsFrame:AddMessage("Raid groups can only be changed out of combat.", 1, 0.2, 0.2, 1) end
            return false
        end
        local canManage = (UnitIsGroupLeader and UnitIsGroupLeader("player"))
            or (UnitIsGroupAssistant and UnitIsGroupAssistant("player"))
        if not canManage then
            if UIErrorsFrame then UIErrorsFrame:AddMessage("Only the raid leader or an assistant can move members.", 1, 0.2, 0.2, 1) end
            return false
        end
        return true
    end
    GetDropSubgroup = function()
        if GetCursorPosition and UIParent.GetEffectiveScale then
            local x, y = GetCursorPosition()
            local scale = UIParent:GetEffectiveScale()
            if scale and scale > 0 then
                x, y = x / scale, y / scale
                for subgroup, card in ipairs(raidGroupCards) do
                    if card:IsShown() and x >= card:GetLeft() and x <= card:GetRight()
                        and y <= card:GetTop() and y >= card:GetBottom() then
                        return subgroup
                    end
                end
            end
        end
        local function FindGroup(frame)
            while frame do
                if frame.ott1RaidSubgroup then return frame.ott1RaidSubgroup end
                frame = frame.GetParent and frame:GetParent()
            end
        end
        local foci = GetMouseFoci and GetMouseFoci()
        if type(foci) == "table" then
            for _, focus in ipairs(foci) do
                local subgroup = FindGroup(focus)
                if subgroup then return subgroup end
            end
        end
        return GetMouseFocus and FindGroup(GetMouseFocus())
    end
    MoveRaidMember = function(row, targetSubgroup)
        if not targetSubgroup or targetSubgroup == row.raidSubgroup then return end
        if not CanMoveRaidMembers() then return end
        if (raidGroupCounts[targetSubgroup] or 0) >= 5 then
            if UIErrorsFrame then UIErrorsFrame:AddMessage("That raid group is full.", 1, 0.2, 0.2, 1) end
            return
        end
        if not SetRaidSubgroup then return end
        SetRaidSubgroup(row.raidIndex, targetSubgroup)
        if C_Timer and C_Timer.After then
            C_Timer.After(0.25, function()
                if friendsFrame and friendsFrame:IsShown() and currentPage == "Raid" and raidPanel and raidPanel:IsShown() then
                    RefreshRaidRoster()
                end
            end)
        end
    end

    for subgroup = 1, 8 do
        local card = CreateFrame("Frame", nil, raidContent, "BackdropTemplate")
        card.ott1RaidSubgroup = subgroup
        card:EnableMouse(true)
        Backdrop(card, { 0.04, 0.04, 0.04, 0.8 }, { 0.25, 0.25, 0.25, 1 })
        card.header = CreateText(card, "Group " .. subgroup, 13, { 1, 0.82, 0.05 })
        card.header:SetPoint("TOPLEFT", card, "TOPLEFT", 7, -4)
        card.count = CreateText(card, "0/5", 13, { 0.7, 0.7, 0.7 })
        card.count:SetPoint("TOPRIGHT", card, "TOPRIGHT", -7, -4)
        card.members = {}
        raidGroupCards[subgroup] = card
    end

    raidMessage = CreateText(raidPanel, "", 13, { 0.7, 0.7, 0.7 })
    raidMessage:SetPoint("CENTER", raidPanel, "CENTER")
    raidPanel:Hide()
end

RefreshRaidRoster = function()
    if not raidPanel or not friendsFrame or not friendsFrame:IsShown() or currentPage ~= "Raid" then return end
    if not IsInRaid or not IsInRaid() or not GetRaidRosterInfo then
        raidScroll:Hide()
        raidMessage:SetText("You are not currently in a raid.")
        raidMessage:Show()
        return
    end

    local groups = {}
    for group = 1, 8 do groups[group] = {}; raidGroupCounts[group] = 0 end
    local maxMembers = MAX_RAID_MEMBERS or 40
    for index = 1, maxMembers do
        local name, rank, subgroup, _, _, classFile, _, online, isDead, _, _, combatRole = GetRaidRosterInfo(index)
        if name then
            subgroup = tonumber(subgroup) or 1
            if not groups[subgroup] then groups[subgroup] = {} end
            groups[subgroup][#groups[subgroup] + 1] = {
                name = name, rank = rank, classFile = classFile,
                online = online, isDead = isDead, combatRole = combatRole,
                raidIndex = index, subgroup = subgroup,
            }
            raidGroupCounts[subgroup] = raidGroupCounts[subgroup] + 1
        end
    end

    local contentWidth = math.max(1, (raidScroll:GetWidth() or 1) - 4)
    local cardWidth = math.floor((contentWidth - 8) / 2)
    local cardHeight, cardGap = 118, 8
    for subgroup = 1, 8 do
        local card = raidGroupCards[subgroup]
        local column = (subgroup - 1) % 2
        local gridRow = math.floor((subgroup - 1) / 2)
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", raidContent, "TOPLEFT", column * (cardWidth + cardGap), -gridRow * (cardHeight + cardGap))
        card:SetSize(cardWidth, cardHeight)
        card.count:SetText((raidGroupCounts[subgroup] or 0) .. "/5")
        card:Show()

        local members = groups[subgroup]
        for memberIndex, member in ipairs(members) do
            local row = card.members[memberIndex]
            if not row then
                row = CreateFrame("Button", nil, card)
                CreateLightweightRowVisuals(row)
                row.roleIcon = row:CreateTexture(nil, "ARTWORK")
                row.roleIcon:SetSize(16, 16)
                row.roleIcon:SetPoint("RIGHT", row, "RIGHT", -5, 0)
                row.status = CreateText(row, "", 11, { 0.65, 0.65, 0.65 })
                row.status:SetPoint("RIGHT", row.roleIcon, "LEFT", -2, 0)
                row.status:SetWidth(36)
                row.status:SetJustifyH("RIGHT")
                row.name = CreateText(row, "", 13)
                row.name:SetJustifyH("LEFT")
                row:RegisterForClicks("LeftButtonUp")
                row:RegisterForDrag("LeftButton")
                row:SetScript("OnEnter", function(self)
                    SetRowBorderColor(self, ACCENT[1], ACCENT[2], ACCENT[3], 1)
                end)
                row:SetScript("OnLeave", function(self) SetRowBorderColor(self, 0, 0, 0, 0) end)
                row:SetScript("OnDragStart", function(self)
                    if not CanMoveRaidMembers() then self._ott1CanDrop = false; return end
                    self._ott1CanDrop = true
                    self:SetAlpha(0.45)
                end)
                row:SetScript("OnDragStop", function(self)
                    self:SetAlpha(1)
                    if not self._ott1CanDrop then return end
                    self._ott1CanDrop = false
                    MoveRaidMember(self, GetDropSubgroup())
                end)
                card.members[memberIndex] = row
            end
            row.raidIndex = member.raidIndex
            row.raidSubgroup = subgroup
            row:SetPoint("TOPLEFT", card, "TOPLEFT", 3, -23 - ((memberIndex - 1) * 18))
            row:SetPoint("TOPRIGHT", card, "TOPRIGHT", -3, -23 - ((memberIndex - 1) * 18))
            row:SetHeight(18)
            row.name:ClearAllPoints()
            row.name:SetPoint("LEFT", row, "LEFT", 6, 0)
            row.name:SetWidth(math.max(1, card:GetWidth() - 68))
            SetEllipsizedText(row.name, member.name)
            local color = member.classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[member.classFile]
            if not member.online then row.name:SetTextColor(0.6, 0.6, 0.6)
            elseif color then row.name:SetTextColor(color.r, color.g, color.b)
            else row.name:SetTextColor(1, 1, 1) end

            local role = member.combatRole
            if (not role or role == "NONE") and UnitGroupRolesAssigned then
                role = UnitGroupRolesAssigned("raid" .. member.raidIndex)
            end
            local roleTexture = RAID_ROLE_TEXTURES[role]
            if roleTexture then row.roleIcon:SetTexture(roleTexture); row.roleIcon:Show()
            else row.roleIcon:Hide() end
            row.status:SetText(not member.online and "Offline" or member.isDead and "Dead" or "")
            row:Show()
        end
        for memberIndex = #members + 1, #card.members do card.members[memberIndex]:Hide() end
    end

    raidContent:SetWidth(contentWidth)
    raidContent:SetHeight(4 * cardHeight + 3 * cardGap)
    raidMessage:Hide()
    raidScroll:Show()
end

local function SelectFriendsPage(page)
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

local function AddTabButton(parent, text, width, x, y, tabButtons, onClick)
    local button = CreateButton(parent, text, width, 22, onClick)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    button.tabName = text
    tabButtons[#tabButtons + 1] = button
    return button
end

local function BuildFriendsFrame()
    if friendsFrame then return end
    friendsFrame = CreateFrame("Frame", "Ott1FriendsMainFrame", UIParent, "BackdropTemplate")
    friendsFrame:SetSize(FRAME_WIDTH, FRAME_HEIGHT)
    friendsFrame:SetPoint("CENTER", UIParent, "CENTER", 0.5, 0)
    friendsFrame:SetFrameStrata("HIGH")
    friendsFrame:SetMovable(true)
    friendsFrame:EnableMouse(true)
    friendsFrame:SetClampedToScreen(true)
    Backdrop(friendsFrame, { 0.05, 0.05, 0.05, 0.8 }, { 0, 0, 0, 1 })
    tinsert(UISpecialFrames, "Ott1FriendsMainFrame")

    local titleBar = CreateFrame("Frame", nil, friendsFrame, "BackdropTemplate")
    titleBar:SetPoint("TOPLEFT", friendsFrame, "TOPLEFT", 1, -1)
    titleBar:SetPoint("TOPRIGHT", friendsFrame, "TOPRIGHT", -1, -1)
    titleBar:SetHeight(26)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function() friendsFrame:StartMoving() end)
    titleBar:SetScript("OnDragStop", function() friendsFrame:StopMovingOrSizing() end)
    friendsFrame.title = CreateText(titleBar, "Contacts", 13)
    friendsFrame.title:SetPoint("CENTER", titleBar, "CENTER")

    local close = CreateFrame("Button", nil, titleBar, "UIPanelCloseButton")
    close:SetSize(20, 20)
    close:SetPoint("RIGHT", titleBar, "RIGHT", 0, 3)
    close:SetScript("OnClick", function() PlayClickSound(); friendsFrame:Hide() end)

    local topLabels = { "Friends", "Recent Allies", "Recruit a Friend" }
    local topWidth = (FRAME_WIDTH - 26) / 3
    for i, label in ipairs(topLabels) do
        local tabLabel = label
        AddTabButton(friendsFrame, label, topWidth, 12 + ((i - 1) * (topWidth + 1)), -30, topTabButtons, function()
            currentTopTab = tabLabel
            if tabLabel == "Friends" then currentBottomTab = "Contacts"; SelectFriendsPage("Contacts")
            else currentBottomTab = nil; SelectFriendsPage(tabLabel) end
        end)
    end
    local bottomLabels = { "Contacts", "Who", "Raid", "Quick Join" }
    local bottomWidth = (FRAME_WIDTH - 27) / 4
    for i, label in ipairs(bottomLabels) do
        local tabLabel = label
        AddTabButton(friendsFrame, label, bottomWidth, 12 + ((i - 1) * (bottomWidth + 1)), -55, bottomTabButtons, function()
            currentTopTab, currentBottomTab = "Friends", tabLabel
            SelectFriendsPage(tabLabel)
        end)
    end

    friendsFrame.searchBox = CreateFrame("EditBox", nil, friendsFrame, "BackdropTemplate")
    friendsFrame.searchBox:SetSize(172, 24)
    friendsFrame.searchBox:SetPoint("TOPRIGHT", friendsFrame, "TOPRIGHT", -12, -82)
    friendsFrame.searchBox:SetAutoFocus(false)
    friendsFrame.searchBox:SetFont(FONT, 13, "THINOUTLINE")
    friendsFrame.searchBox:SetTextColor(1, 1, 1)
    friendsFrame.searchBox:SetTextInsets(6, 6, 0, 0)
    Backdrop(friendsFrame.searchBox, { 0, 0, 0, 1 }, { 0.25, 0.25, 0.25, 1 })
    friendsFrame.searchPlaceholder = CreateText(friendsFrame.searchBox, "Search Battletags...", 13, { 0.5, 0.5, 0.5 })
    friendsFrame.searchPlaceholder:SetPoint("LEFT", friendsFrame.searchBox, "LEFT", 6, 0)
    friendsFrame.searchBox:SetScript("OnTextChanged", function(self)
        friendsFrame.searchPlaceholder:SetShown((self:GetText() or "") == "")
        RefreshList()
    end)
    friendsFrame.searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    friendsFrame.searchBox:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)

    friendsFrame.statusButton = CreateButton(friendsFrame, "Online", 76, 24, function(self)
        if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
        MenuUtil.CreateContextMenu(self, function(_, root)
            for _, status in ipairs(STATUS_OPTIONS) do
                root:CreateRadio(STATUS_LABELS[status],
                    function() return (OwnPresence()) == status end,
                    function()
                        SetOwnPresence(status)
                        friendsFrame.statusButton.label:SetText(STATUS_SHORT[status])
                        C_Timer.After(0.5, RefreshList)
                    end)
            end
        end)
    end)
    -- Sits between the BattleTag panel (12..132) and the search box.
    friendsFrame.statusButton:SetPoint("TOPLEFT", friendsFrame, "TOPLEFT", 136, -82)

    local status = CreateFrame("Frame", nil, friendsFrame, "BackdropTemplate")
    status:SetPoint("BOTTOMLEFT", friendsFrame, "BOTTOMLEFT", 1, 1)
    status:SetPoint("BOTTOMRIGHT", friendsFrame, "BOTTOMRIGHT", -1, 1)
    status:SetHeight(20)
    Backdrop(status, { 0.1, 0.1, 0.1, 1 }, { 0, 0, 0, 0 })
    CreateText(status, "|cFF3FC7EBott1|r|cFFFFFFFFUI Friends|r", 13):SetPoint("LEFT", status, "LEFT", 5, 0)
    friendsFrame.friendCount = CreateText(status, "", 13)
    friendsFrame.friendCount:SetPoint("RIGHT", status, "RIGHT", -5, 0)

    contentHost = CreateFrame("Frame", nil, friendsFrame)
    contentHost:SetPoint("TOPLEFT", friendsFrame, "TOPLEFT", 12, -121)
    contentHost:SetPoint("BOTTOMRIGHT", friendsFrame, "BOTTOMRIGHT", -12, 50)
    contentHost:SetFrameLevel(friendsFrame:GetFrameLevel() + 1)
    CreateScrollList(contentHost)
    friendsFrame.pageMessage = CreateText(contentHost, "", 13, { 0.7, 0.7, 0.7 })
    friendsFrame.pageMessage:SetPoint("CENTER", contentHost, "CENTER")
    friendsFrame.pageMessage:Hide()
    BuildRaidRosterPanel()

    local footerButtonWidth = (FRAME_WIDTH - 26) / 3
    local addButton = CreateButton(friendsFrame, "Add Friend", footerButtonWidth, 24, function()
        addFriendPopup:Show()
        addFriendPopup.editBox:SetFocus()
    end)
    addButton:SetPoint("BOTTOMLEFT", friendsFrame, "BOTTOMLEFT", 12, 23)
    local ignoreButton = CreateButton(friendsFrame, "Ignore List", footerButtonWidth, 24, function()
        currentTopTab, currentBottomTab = "Friends", nil
        SelectFriendsPage("Ignore List")
    end)
    ignoreButton:SetPoint("BOTTOM", friendsFrame, "BOTTOM", 0, 23)
    local messageButton = CreateButton(friendsFrame, "Send Message", footerButtonWidth, 24, function()
        if selectedFriend then WhisperFriend(selectedFriend)
        else ChatFrame_OpenChat("/w ") end
    end)
    messageButton.suppressClickSound = true
    messageButton:SetPoint("BOTTOMRIGHT", friendsFrame, "BOTTOMRIGHT", -12, 23)

    friendsFrame:HookScript("OnShow", function()
        UpdateOwnStatusButton()
        SelectFriendsPage(currentPage)
    end)
    friendsFrame:Hide()
    BuildPopups()
    UpdateTabStyles()
end

local function StyleFriendsFrame()
    BuildFriendsFrame()
    if not _G.Ott1FriendsInitComplete then
        _G.Ott1FriendsInitComplete = true
        AddAssignMenuOption()
    end
    if FriendsFrame and not FriendsFrame._ott1HideHook then
        FriendsFrame._ott1HideHook = true
        FriendsFrame:HookScript("OnShow", function(self)
            self:Hide()
            if friendsFrame and not friendsFrame:IsShown() then friendsFrame:Show() end
        end)
    end
    if type(ToggleFriendsFrame) == "function" and not _G.Ott1FriendsToggleOverride then
        _G.Ott1FriendsToggleOverride = true
        _G.ToggleFriendsFrame = function()
            if friendsFrame:IsShown() then friendsFrame:Hide() else friendsFrame:Show() end
        end
    end
    if FriendsFrame then FriendsFrame:Hide() end
    StyleBattleNetFrame()
    local statusDropDown = _G.FriendsFrameStatusDropDown
    if statusDropDown then
        if not statusDropDown._ott1HiddenHook then
            statusDropDown._ott1HiddenHook = true
            statusDropDown:HookScript("OnShow", function(self) self:Hide() end)
        end
        statusDropDown:Hide()
    end
    AddAssignMenuOption()
    RefreshList()
end

local events = CreateFrame("Frame")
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
