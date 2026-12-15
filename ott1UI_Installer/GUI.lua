-- ott1UI window, built from plain Blizzard frames (no libraries).
local ott1 = ott1UI
local FONT = [[Interface\AddOns\ott1UI\Media\Fonts\Expressway.TTF]]
local FAIL_SOUND = [[Interface\AddOns\ott1UI\Media\Sounds\OhNo.ogg]]
local ACCENT = { 0.247, 0.780, 0.922 } -- 3FC7EB
local WIDTH, HEIGHT = 500, 560
local BTN_H, BTN_STEP = 24, 26

local function Backdrop(frame, bg, border)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    frame:SetBackdropColor(unpack(bg))
    frame:SetBackdropBorderColor(unpack(border))
end

local function Text(parent, text, size, r, g, b)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, "THINOUTLINE")
    fs:SetTextColor(r or 1, g or 1, b or 1)
    fs:SetText(text)
    return fs
end

local function DisableButton(b)
    b:Disable()
    b:SetBackdropBorderColor(0, 0, 0, 1)
    b:SetBackdropColor(0.08, 0.08, 0.08, 1)
    b.label:SetTextColor(0.5, 0.5, 0.5)
end

local function Button(parent, text, width, onClick, silent, disableOnClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, BTN_H)
    Backdrop(b, { 0.12, 0.12, 0.12, 1 }, { 0, 0, 0, 1 })
    b.label = Text(b, text, 14)
    b.label:SetPoint("CENTER")
    b:SetScript("OnEnter", function(self)
        if self:IsEnabled() then
            self:SetBackdropBorderColor(ACCENT[1], ACCENT[2], ACCENT[3], 1)
        end
    end)
    b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0, 0, 0, 1) end)
    b:SetScript("OnClick", function(self)
        local ok = onClick(self)
        if not silent then
            if ok == false then
                PlaySoundFile(FAIL_SOUND, "Master")
            else
                PlaySound(888)
            end
        end
        if disableOnClick and ok ~= false then
            DisableButton(self)
        end
    end)
    return b
end

-- Simple top-to-bottom layout helper for a view.
local function Column(parent)
    local col = { y = -70 }
    function col:Header(text)
        local h = Text(parent, text, 20, 0.25, 1, 1)
        h:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, self.y)
        self.y = self.y - 35
    end
    function col:Button(text, onClick, disableOnClick)
        local b = Button(parent, text, WIDTH - 40, onClick, nil, disableOnClick)
        b:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, self.y)
        self.y = self.y - BTN_STEP
        return b
    end
    function col:Gap(n) self.y = self.y - n end
    return col
end

local function ApplyCVars(which)
    if which == "camera" or which == "all" then
        SetCVar("cameraDistanceMaxZoomFactor", 2.6)
    end
    if which == "fct" or which == "all" then
        SetCVar("floatingCombatTextCombatDamageDirectionalScale_v2", 4)
    end
    if which == "chat" or which == "all" then
        for i = 1, NUM_CHAT_WINDOWS do
            local chat = _G["ChatFrame" .. i]
            if chat and chat:IsShown() then FCF_SetChatWindowFontSize(chat, chat, 14) end
        end
    end
end

local function Build()
    local f = CreateFrame("Frame", "Ott1MainGUI", UIParent, "BackdropTemplate")
    f:SetSize(WIDTH, HEIGHT)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    Backdrop(f, { 0.05, 0.05, 0.05, 0.95 }, { 0, 0, 0, 1 })
    tinsert(UISpecialFrames, "Ott1MainGUI")

    -- Title bar (drag to move)
    local bar = CreateFrame("Frame", nil, f, "BackdropTemplate")
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    bar:SetHeight(20)
    Backdrop(bar, { 0.1, 0.1, 0.1, 1 }, { 0, 0, 0, 0 })
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() f:StartMoving() end)
    bar:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
    Text(bar, "|cFF3FC7EBott1|rUI", 14):SetPoint("CENTER")

    local close = CreateFrame("Button", nil, bar, "UIPanelCloseButton")
    close:SetSize(20, 20)
    close:SetPoint("RIGHT", 0, 0)
    close:SetScript("OnClick", function() f:Hide() end)

    -- Status bar
    local version = C_AddOns.GetAddOnMetadata("ott1UI", "Version") or ""
    local status = CreateFrame("Frame", nil, f, "BackdropTemplate")
    status:SetPoint("BOTTOMLEFT", 1, 1)
    status:SetPoint("BOTTOMRIGHT", -1, 1)
    status:SetHeight(20)
    Backdrop(status, { 0.1, 0.1, 0.1, 1 }, { 0, 0, 0, 0 })
    Text(status, "by |cFF3FC7EBott1|r", 14):SetPoint("LEFT", 5, 0)
    Text(status, "Version: " .. version, 14):SetPoint("CENTER")

    -- Views
    local home = CreateFrame("Frame", nil, f); home:SetAllPoints()
    local addons = CreateFrame("Frame", nil, f); addons:SetAllPoints(); addons:Hide()
    local cvars = CreateFrame("Frame", nil, f); cvars:SetAllPoints(); cvars:Hide()

    local current = home
    local function Show(view) current:Hide(); view:Show(); current = view end

    local tabs = { { "Profiles", addons }, { "CVars", cvars } }
    for i, tab in ipairs(tabs) do
        local b = Button(f, tab[1], 120, function() Show(tab[2]) end, true)
        b:SetPoint("TOPRIGHT", f, "TOPRIGHT", -3 - ((#tabs - i) * 125), -24)
    end

    -- Home
    local title = Text(home, "|cFF3FC7EBott1|rUI", 60)
    title:SetPoint("CENTER", 0, 150)
    local loader = Text(home, "For alts, please use /oui load", 24)
    loader:SetPoint("CENTER", 0, 112)
    local logo = home:CreateTexture(nil, "OVERLAY")
    logo:SetSize(256, 256)
    logo:SetPoint("CENTER", 0, -40)
    logo:SetTexture([[Interface\AddOns\ott1UI\Media\Orangutang_cropped.png]])

    -- Profiles
    local a = Column(addons)
    a:Header("Express Install")
    a:Button("Import Everything", function() return ott1:ImportAll() end)
    a:Gap(24)
    a:Header("Advanced Install")
    a:Button("BigWigs", function() return ott1:ImportBigWigs() end, true)
    a:Button("Northern Sky Raid Tools", function() return ott1:ImportNSRT() end, true)
    a:Button("Edit Mode", function() return ott1:ImportEditMode() end, true)
    if ott1:IsOwner() then
        local hasMyslot = false
        if ott1.GetMyslotClass then
            local _, found = ott1:GetMyslotClass()
            hasMyslot = found and true or false
        end
        local myslotBtn = a:Button("Myslot (" .. (UnitClass("player")) .. ")", function()
            if ott1.ImportMyslot then
                return ott1:ImportMyslot()
            end
            return false
        end, true)
        if not hasMyslot then
            DisableButton(myslotBtn)
            myslotBtn.label:SetText("Myslot (no profile for this class)")
        end
    end
    a:Button("Baganator", function() return ott1:ImportBaganator() end, true)
    a:Button("EllesmereUI", function() return ott1:ImportEUI() end, true)
    a:Gap(24)
    a:Header("Finish Installation")
    a:Button("|cFF00FF00Finish & Reload|r", ReloadUI)

    -- CVars
    local c = Column(cvars)
    c:Header("Express Setup")
    c:Button("Setup All CVars", function() ApplyCVars("all"); print("|cFF3FC7EBott1:|r All CVars applied!") end)
    c:Gap(24)
    c:Header("Advanced Setup")
    c:Button("Max Camera Distance", function() ApplyCVars("camera"); print("|cFF3FC7EBott1:|r Max camera zoom distance increased.") end, true)
    c:Button("Floating Combat Text", function() ApplyCVars("fct"); print("|cFF3FC7EBott1:|r Floating combat text set up.") end, true)
    c:Button("Chat Font Size", function() ApplyCVars("chat"); print("|cFF3FC7EBott1:|r Chat font size set to 14.") end, true)
    c:Gap(24)
    c:Header("Finish Installation")
    c:Button("|cFF00FF00Finish & Reload|r", ReloadUI)

    return f
end

function ott1:ToggleGUI()
    if not self.frame then
        self.frame = Build()
        return
    end
    self.frame:SetShown(not self.frame:IsShown())
end