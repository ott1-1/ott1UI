-- ott1UI Friends: friends window styling, custom groups, and sorted presentation.
FONT = [[Interface\AddOns\ott1UI\Media\Fonts\Expressway.TTF]]
ACCENT = { 0.247, 0.780, 0.922 }
DARK = { 0.05, 0.05, 0.05, 0.9 }
ROW_HEIGHT = 31
GROUP_ROW_HEIGHT = 21
FRAME_WIDTH, FRAME_HEIGHT = 401, 560
GROUP_FAVORITES = "Favourites"
RAID_ROLE_MEDIA = "Interface\\AddOns\\EllesmereUIRaidFrames\\Media\\"
RAID_ROLE_TEXTURES = {
    TANK = RAID_ROLE_MEDIA .. "tank.png",
    HEALER = RAID_ROLE_MEDIA .. "healer.png",
    DAMAGER = RAID_ROLE_MEDIA .. "dps.png",
}
FRIEND_LIST_PAGES = { Contacts = true, Friends = true, ["Recent Allies"] = true }
NATIVE_PANELS = {
    ["Recruit a Friend"] = "RecruitAFriendFrame", Who = "WhoFrame",
    ["Quick Join"] = "QuickJoinFrame",
}
EXTERNAL_PANELS = { "RecentAlliesFrame", "RecruitAFriendFrame", "WhoFrame", "QuickJoinFrame", "IgnoreListFrame" }
FRIEND_UPDATE_EVENTS = {
    FRIENDLIST_UPDATE = true, BN_FRIEND_INFO_CHANGED = true,
    BN_FRIEND_LIST_SIZE_CHANGED = true, BN_INFO_CHANGED = true,
    PLAYER_FLAGS_CHANGED = true, BN_CUSTOM_MESSAGE_CHANGED = true,
}
FRIEND_GAME_NAMES = {
    [BNET_CLIENT_SC2 or "S2"] = "StarCraft II",
    [BNET_CLIENT_D3 or "D3"] = "Diablo III",
    [BNET_CLIENT_WTCG or "WTCG"] = "Hearthstone",
    [BNET_CLIENT_HEROES or "Hero"] = "Heroes of the Storm",
    [BNET_CLIENT_OVERWATCH or "Pro"] = "Overwatch",
}
friendSortScratch = {}
contentHost, currentPage = nil, "Contacts"
currentTopTab, currentBottomTab = "Friends", "Contacts"
topTabButtons, bottomTabButtons = {}, {}

ott1UIFriendsDB = ott1UIFriendsDB or {}
db = ott1UIFriendsDB
db.groups = db.groups or {}
db.assignments = db.assignments or {}
db.groupOrder = db.groupOrder or {}
db.collapsed = db.collapsed or {}
for i, group in ipairs(db.groups) do db.groupOrder[group] = db.groupOrder[group] or i end

function ApplyFont(fontString)
    if fontString and fontString.SetFont then fontString:SetFont(FONT, 13, "THINOUTLINE") end
end

function StyleTextTree(frame)
    if not frame or not frame.GetRegions then return end
    for _, region in ipairs({ frame:GetRegions() }) do
        if region and region.GetObjectType and region:GetObjectType() == "FontString" then ApplyFont(region) end
    end
    for _, child in ipairs({ frame:GetChildren() }) do StyleTextTree(child) end
end

function Backdrop(frame, bg, border)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    frame:SetBackdropColor(unpack(bg))
    frame:SetBackdropBorderColor(unpack(border))
end

function CreateLightweightRowVisuals(frame)
    frame.rowBackground = frame:CreateTexture(nil, "BACKGROUND")
    frame.rowBackground:SetAllPoints(frame)
    frame.rowBorder = {}
    for i = 1, 4 do
        local edge = frame:CreateTexture(nil, "OVERLAY")
        edge:SetColorTexture(1, 1, 1, 1)
        edge:SetVertexColor(0, 0, 0, 1)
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

function SetRowBorderColor(frame, r, g, b, a)
    for i = 1, 4 do frame.rowBorder[i]:SetVertexColor(r, g, b, a) end
end

function SetRowBackgroundColor(frame, r, g, b, a)
    local background = frame.rowBackground
    if not background._ott1Textured then
        background:SetColorTexture(1, 1, 1, 1)
        background._ott1Textured = true
    end
    background:SetVertexColor(r, g, b, a)
end

function PlayClickSound()
    if PlaySound then PlaySound(799) end -- BigWigs window close: SOUNDKIT.GS_TITLE_OPTION_EXIT
end

function OwnPresence()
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

STATUS_SHORT = { Online = "Online", Away = "Away", DnD = "DnD", Offline = "Offline" }

function UpdateOwnStatusButton()
    if not friendsFrame or not friendsFrame.statusButton then return end
    local presence = OwnPresence()
    friendsFrame.statusButton.label:SetText(STATUS_SHORT[presence] or presence)
end

STATUS_OPTIONS = { "Online", "Away", "DnD", "Offline" }
STATUS_LABELS = { Online = "Online", Away = "Away", DnD = "Do Not Disturb", Offline = "Appear Offline" }

function OwnFlags()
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

function SetOwnPresence(status)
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

function CreateText(parent, text, size, color)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size or 13, "THINOUTLINE")
    fs:SetTextColor(unpack(color or { 1, 1, 1 }))
    fs:SetText(text or "")
    return fs
end

function SetEllipsizedText(fontString, text)
    text = tostring(text or "")
    local width = fontString:GetWidth()
    if width and width > 0 and fontString._ott1EllipsisText == text and fontString._ott1EllipsisWidth == width then return end
    fontString:SetWordWrap(false)
    if fontString.SetNonSpaceWrap then fontString:SetNonSpaceWrap(false) end
    if fontString.SetMaxLines then fontString:SetMaxLines(1) end
    fontString:SetText(text)
    if not width or width <= 0 or fontString:GetStringWidth() <= width then
        if width and width > 0 then
            fontString._ott1EllipsisText = text
            fontString._ott1EllipsisWidth = width
        end
        return
    end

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
    fontString._ott1EllipsisText = text
    fontString._ott1EllipsisWidth = width
end

function CreateButton(parent, text, width, height, onClick)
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

function FriendKey(name, server)
    local fullName = name or ""
    if server and server ~= "" then fullName = fullName .. "-" .. server end
    return "WOW:" .. fullName
end

function ReadableString(value)
    if value == nil or (issecretvalue and issecretvalue(value)) then return nil end
    if type(value) ~= "string" or value == "" then return nil end
    if value:find("|K", 1, true) then return nil end
    return value
end

-- bnetAccountID is temporary and changes on a full client restart, so groups
-- are stored by BattleTag. A title whisper target covers friends with no tag.
function StableBattleNetKey(info)
    if not info then return nil end
    local tag = ReadableString(info.battleTag)
    if tag then return "BT:" .. tag end
    local id = info.bnetAccountID
    if not id or not C_BattleNet or not C_BattleNet.GetDefaultTitleWhisperTarget then return nil end
    local ok, target = pcall(C_BattleNet.GetDefaultTitleWhisperTarget, id)
    target = ok and ReadableString(target) or nil
    if target then return "TITLE:" .. target end
end

function IsBattleNetApp(clientProgram)
    return clientProgram == (BNET_CLIENT_APP or "BSAp") or clientProgram == "BSAp" or clientProgram == "App"
end

function AddUniqueDetailPart(parts, value)
    if not value or value == "" then return end
    local normalized = strlower(value)
    for _, existing in ipairs(parts) do
        if strlower(existing):find(normalized, 1, true) then return end
    end
    parts[#parts + 1] = value
end

function PrepareFriendEntry(entry)
    local sortName = entry.battleTag or entry.bnetAccountName or entry.accountName or entry.name or ""
    entry.sortKey = strlower(tostring(sortName))
    entry.sortCategory = entry.inGame and 1 or entry.online and 2 or 3
    entry.searchKey = strlower((entry.battleTag or "") .. " " .. (entry.accountName or "") .. " " .. (entry.name or ""))
    return entry
end

function FriendInfoList()
    local entries = {}
    local onlineCount = 0
    local friendList = C_FriendList
    local battleNet = C_BattleNet
    local getFriendInfo = friendList and friendList.GetFriendInfoByIndex
    local numFriends = friendList and friendList.GetNumFriends and friendList.GetNumFriends() or 0
    local wowClient = BNET_CLIENT_WOW or "WoW"
    local projectID = WOW_PROJECT_ID
    local getRealmName = GetRealmName
    local offlineIcon, afkIcon, dndIcon, onlineIcon = FRIENDS_TEXTURE_OFFLINE, FRIENDS_TEXTURE_AFK, FRIENDS_TEXTURE_DND, FRIENDS_TEXTURE_ONLINE
    for i = 1, numFriends do
        local info = getFriendInfo(i)
        if info and info.name then
            local connected = info.connected
            local entry = {
                key = FriendKey(info.name), name = info.name,
                note = info.notes or info.note,
                gameProgram = connected and wowClient or nil,
                realmName = info.realmName or info.realm or (connected and getRealmName and getRealmName()),
                zoneName = info.area,
                detail = not connected and "Offline" or (info.area or ""),
                online = connected, favorite = false, level = info.level,
                faction = info.faction or info.factionName, isWoW = true,
                wowProjectID = projectID,
                inGame = connected,
                presenceIcon = not connected and offlineIcon
                    or info.status == "AFK" and afkIcon
                    or info.status == "DND" and dndIcon or onlineIcon,
            }
            PrepareFriendEntry(entry)
            if connected then onlineCount = onlineCount + 1 end
            entries[#entries + 1] = entry
        end
    end

    local getAccountInfo = battleNet and battleNet.GetFriendAccountInfo
    local getNumGameAccounts = battleNet and battleNet.GetFriendNumGameAccounts
    local getGameAccountInfo = battleNet and battleNet.GetFriendGameAccountInfo
    if getAccountInfo and BNGetNumFriends then
        local isBattleNetApp = IsBattleNetApp
        local addUniqueDetailPart = AddUniqueDetailPart
        local total = BNGetNumFriends()
        for i = 1, total do
            local info = getAccountInfo(i)
            if info and info.bnetAccountID then
                local game = info.gameAccountInfo
                if info.isOnline and getNumGameAccounts and getGameAccountInfo then
                    local gameAccounts = getNumGameAccounts(i)
                    for gameIndex = 1, gameAccounts do
                        local candidate = getGameAccountInfo(i, gameIndex)
                        if candidate and candidate.isOnline and not isBattleNetApp(candidate.clientProgram) then
                            game = candidate
                            break
                        end
                    end
                end
                local gamePlaying = game and game.isOnline and not isBattleNetApp(game.clientProgram) or false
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
                    addUniqueDetailPart(parts, game.richPresence)
                    addUniqueDetailPart(parts, game.areaName)
                    addUniqueDetailPart(parts, game.realmDisplayName or game.realmName)
                    detail = table.concat(parts, " - ")
                end
                local isWoW = game and game.clientProgram == wowClient
                local presenceIcon = offlineIcon
                if online then
                    if isDND then presenceIcon = dndIcon
                    elseif isAway then presenceIcon = afkIcon
                    elseif game and isBattleNetApp(game.clientProgram) then presenceIcon = "Interface\\ChatFrame\\UI-ChatIcon-ArmoryChat"
                    else presenceIcon = onlineIcon end
                end
                local entry = {
                    key = StableBattleNetKey(info), isBNet = true, bnetAccountID = info.bnetAccountID, name = name,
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
                PrepareFriendEntry(entry)
                if online then onlineCount = onlineCount + 1 end
                entries[#entries + 1] = entry
            end
        end
    end
    entries.onlineCount = onlineCount
    return entries
end

function UpdateFriendCount(friends)
    if not friendsFrame or not friendsFrame.friendCount or not friends then return end
    local onlineCount = friends.onlineCount
    if onlineCount == nil then
        onlineCount = 0
        for i = 1, #friends do if friends[i].online then onlineCount = onlineCount + 1 end end
    end
    footerFriendOnline, footerFriendTotal = onlineCount, #friends
    UpdateFooterCounts()
end

footerFriendOnline, footerFriendTotal = 0, 0
footerGuildOnline, footerGuildTotal = 0, 0

function UpdateFooterCounts()
    if not friendsFrame or not friendsFrame.friendCount or not friendsFrame:IsShown() then return end
    if friendsFrame.guildCount then
        friendsFrame.guildCount:SetText("Guild: " .. footerGuildOnline .. "/" .. footerGuildTotal)
    end
    friendsFrame.friendCount:SetText("Friends: " .. footerFriendOnline .. "/" .. footerFriendTotal)
end

function UpdateGuildCount()
    if not friendsFrame or not friendsFrame:IsShown() then return end
    local total, online = 0, 0
    if IsInGuild and IsInGuild() and GetNumGuildMembers then
        total, online = GetNumGuildMembers()
    end
    footerGuildOnline, footerGuildTotal = online or 0, total or 0
    UpdateFooterCounts()
end

function RequestGuildRoster()
    if not friendsFrame or not friendsFrame:IsShown() then return end
    if IsInGuild and IsInGuild() then
        if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster()
        elseif GuildRoster then GuildRoster() end
    end
    UpdateGuildCount()
end

friendSnapshot, friendSnapshotDirty = nil, true

function InvalidateFriendSnapshot()
    friendSnapshotDirty = true
end

function GetFriendSnapshot()
    if friendSnapshotDirty or not friendSnapshot then
        friendSnapshot = FriendInfoList()
        friendSnapshotDirty = false
    end
    return friendSnapshot
end

do
    local refreshQueued = false
    function ScheduleFriendsRefresh()
        if refreshQueued then return end
        refreshQueued = true
        local function Run()
            refreshQueued = false
            if not friendsFrame or not friendsFrame:IsShown() then return end
            if FRIEND_LIST_PAGES[currentPage] then RefreshList()
            else
                UpdateOwnStatusButton()
                UpdateFriendCount(GetFriendSnapshot())
                UpdateGuildCount()
            end
        end
        if C_Timer and C_Timer.After then C_Timer.After(0.05, Run) else Run() end
    end
end

function WhisperFriend(friend)
    if not friend then return end
    PlayClickSound()
    if friend.isBNet then
        local target = friend.bnetAccountName or friend.battleTag or friend.accountName or friend.name
        if target and ChatFrame_SendSmartTell then ChatFrame_SendSmartTell(target)
        elseif target and ChatFrame_SendTell then ChatFrame_SendTell(target) end
    elseif friend.name and ChatFrame_SendTell then
        ChatFrame_SendTell(friend.name)
    end
end

function FriendGameName(friend)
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

function ShowFriendTooltip(row, friend)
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

function GroupFor(key)
    return db.assignments[key]
end

function ShiftScrollBarRight(scrollFrame, amount)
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

function CreateScrollList(parent)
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

function CreateFriendRow(index)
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
    row.deleteButton.label:SetPoint("CENTER", row.deleteButton, "CENTER", 1.5, 0.5)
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
        if friend.isBNet then
            if friend.bnetAccountID and FriendsFrame_ShowBNDropdown then
                FriendsFrame_ShowBNDropdown(friend.name, friend.online, nil, nil, nil, true, friend.bnetAccountID)
            end
        else
            if FriendsFrame_ShowDropdown then FriendsFrame_ShowDropdown(friend.name, friend.online, nil, nil, nil, true) end
        end
    end)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    return row
end

RefreshList = function()
    if not list or not db or not FRIEND_LIST_PAGES[currentPage] then return end
    if friendsFrame and not friendsFrame:IsShown() then return end
    UpdateOwnStatusButton()
    local source = currentPage == "Recent Allies" and RecentAllyInfoList() or GetFriendSnapshot()
    local summaryFriends = currentPage == "Recent Allies" and GetFriendSnapshot() or source
    UpdateFriendCount(summaryFriends)
    local searchText = friendsFrame and friendsFrame.searchBox and strlower(strtrim(friendsFrame.searchBox:GetText() or "")) or ""
    local friends = source
    if searchText ~= "" then
        friends = {}
        for i = 1, #source do
            local friend = source[i]
            local haystack = friend.searchKey or strlower((friend.battleTag or "") .. " " .. (friend.accountName or "") .. " " .. (friend.name or ""))
            if haystack:find(searchText, 1, true) then friends[#friends + 1] = friend end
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
    local bucketOnline = {}
    if currentPage ~= "Recent Allies" then
        for i = 1, #friends do
            local friend = friends[i]
            local target = friend.favorite and GROUP_FAVORITES or GroupFor(friend.key)
            if not target or not buckets[target] then target = "Unassigned" end
            local bucket = buckets[target]
            bucket[#bucket + 1] = friend
            if friend.online then bucketOnline[target] = (bucketOnline[target] or 0) + 1 end
        end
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
        local recentOnline = 0
        for i = 1, #friends do if friends[i].online then recentOnline = recentOnline + 1 end end
        bucketOnline["Recent Allies"] = recentOnline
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
            row.groupToggle.label:SetText(db.collapsed[entry.header] and "+" or "-")
            row.groupToggle.label:ClearAllPoints()
            row.groupToggle.label:SetPoint("CENTER", row.groupToggle, "CENTER", 0.5, db.collapsed[entry.header] and 0.5 or 1.5)
            row.groupToggle:SetShown(entry.header ~= "Recent Allies")
            row.presence:Hide(); row.accountName:Hide(); row.level:Hide()
            row.detail._ott1EllipsisText = nil
            local total = #(buckets[entry.header] or {})
            local online = bucketOnline[entry.header] or 0
            row.detail:SetText(online .. "/" .. total)
            row.detail:SetTextColor(1, 0.82, 0.05)
            row.detail:SetWidth(60)
            row.detail:SetJustifyH("RIGHT")
            row.deleteButton:SetShown(entry.header ~= GROUP_FAVORITES and entry.header ~= "Unassigned" and entry.header ~= "Recent Allies")
            row.detail:ClearAllPoints()
            row.detail:SetPoint("RIGHT", row, "RIGHT", -25, 0)
            row:Enable()
            SetRowBackgroundColor(row, 0, 0, 0, 0)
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
            SetRowBackgroundColor(row, 0.10, 0.10, 0.10, 0.75)
        end
        row:Show()
        offsetY = offsetY + rowHeight
    end
    for i = #ordered + 1, #list.rows do list.rows[i]:Hide() end

    listContent:SetHeight(math.max(offsetY, 1))
    listContent:SetWidth(list:GetWidth())
end

function TabFont(tab)
    return tab and (tab.Text or (tab.GetFontString and tab:GetFontString()))
end

function StyleTabColors(tabs, selectedIndex)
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

function CreateReplacementTab(parent, text, width, height, onClick)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width, height)
    Backdrop(button, { 0.02, 0.02, 0.02, 1 }, { 0.18, 0.18, 0.18, 1 })
    button.label = CreateText(button, text or "", 13, { 0.55, 0.55, 0.55 })
    button.label:SetPoint("CENTER", button, "CENTER")
    button:SetScript("OnClick", onClick)
    return button
end

function RemoveTabHighlights(tab)
    if not tab then return end
    if tab.LeftHighlight then tab.LeftHighlight:Hide() end
    if tab.RightHighlight then tab.RightHighlight:Hide() end
end

function StyleTabSystem(header)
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

function LayoutHeaderTabs(frame)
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

function StyleBottomTabs(frame)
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

function StyleBattleNetFrame()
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

function UpdateTabStyles()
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

function AddTabButton(parent, text, width, x, y, tabButtons, onClick)
    local button = CreateButton(parent, text, width, 22, onClick)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    button.tabName = text
    tabButtons[#tabButtons + 1] = button
    return button
end

function BuildFriendsFrame()
    if friendsFrame then return end
    friendsFrame = CreateFrame("Frame", "Ott1FriendsMainFrame", UIParent, "BackdropTemplate")
    friendsFrame:SetSize(FRAME_WIDTH, FRAME_HEIGHT)
    -- Same corner the default friends list uses, so a reload does not open it in the middle.
    friendsFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -259)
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
    local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("ott1UI_Friends", "Version")
        or GetAddOnMetadata and GetAddOnMetadata("ott1UI_Friends", "Version") or ""
    CreateText(status, "|cFF3FC7EBott1|r|cFFFFFFFFUI Friends v" .. version .. "|r", 13):SetPoint("LEFT", status, "LEFT", 5, 0)
    friendsFrame.friendCount = CreateText(status, "", 13)
    friendsFrame.friendCount:SetPoint("RIGHT", status, "RIGHT", -5, 0)
    local separator = status:CreateTexture(nil, "ARTWORK")
    separator:SetColorTexture(1, 1, 1, 0.55)
    separator:SetSize(1, 12)
    separator:SetPoint("RIGHT", friendsFrame.friendCount, "LEFT", -11, 0)
    friendsFrame.guildCount = CreateText(status, "", 13)
    friendsFrame.guildCount:SetPoint("RIGHT", separator, "LEFT", -8, 0)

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
        SetFriendsEventsEnabled(true)
        InvalidateFriendSnapshot()
        UpdateOwnStatusButton()
        RequestGuildRoster()
        SelectFriendsPage(currentPage)
    end)
    friendsFrame:HookScript("OnHide", function()
        SetFriendsEventsEnabled(false)
    end)
    friendsFrame:Hide()
    BuildPopups()
    UpdateTabStyles()
end

function InstallFriendsFrameHooks()
    if FriendsFrame and not FriendsFrame._ott1HideHook then
        FriendsFrame._ott1HideHook = true
        FriendsFrame:HookScript("OnShow", function(self)
            EnsureFriendsUI()
            self:Hide()
            if friendsFrame and not friendsFrame:IsShown() then friendsFrame:Show() end
        end)
    end
    if type(ToggleFriendsFrame) == "function" and not _G.Ott1FriendsToggleOverride then
        _G.Ott1FriendsToggleOverride = true
        _G.ToggleFriendsFrame = function()
            EnsureFriendsUI()
            if friendsFrame:IsShown() then friendsFrame:Hide() else friendsFrame:Show() end
        end
    end
    local statusDropDown = _G.FriendsFrameStatusDropDown
    if statusDropDown then
        if not statusDropDown._ott1HiddenHook then
            statusDropDown._ott1HiddenHook = true
            statusDropDown:HookScript("OnShow", function(self) self:Hide() end)
        end
        statusDropDown:Hide()
    end
end

function EnsureFriendsUI()
    if friendsFrame then return end
    StyleFriendsFrame()
end

function StyleFriendsFrame()
    BuildFriendsFrame()
    if not _G.Ott1FriendsInitComplete then
        _G.Ott1FriendsInitComplete = true
        AddAssignMenuOption()
    end
    InstallFriendsFrameHooks()
    if FriendsFrame then FriendsFrame:Hide() end
    StyleBattleNetFrame()
    AddAssignMenuOption()
    if friendsFrame:IsShown() then RefreshList() end
end
