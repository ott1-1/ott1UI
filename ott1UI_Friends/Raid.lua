-- ott1UI Friends: Raid module.
function BuildRaidRosterPanel()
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
        local contentWidth = math.max(1, (width or 1) - 4)
        if contentWidth == self._ott1LayoutWidth then return end
        self._ott1LayoutWidth = contentWidth
        raidContent:SetWidth(contentWidth)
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
    local maxMembers = GetNumGroupMembers and GetNumGroupMembers() or 0
    local getRaidRosterInfo = GetRaidRosterInfo
    for index = 1, maxMembers do
        local name, rank, subgroup, _, _, classFile, _, online, isDead, _, _, combatRole = getRaidRosterInfo(index)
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

