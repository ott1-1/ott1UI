-- ott1UI core: registers the slash commands and applies the queued EllesmereUI
-- profile after /oui load reloads the UI.
-- ott1UI_Installer and ott1UI_Loader are LoadOnDemand and are only loaded
-- when /ott1 or /oui (or /oui load) is typed.
ott1UI = ott1UI or {}
local ShowCDMNukePopup
local CHAT_SUCCESS = "|cFF3FC7EBott1|rUI: "
local CHAT_ERROR = "|cFFFF0000ott1|rUI: "

SLASH_OTTONEUI1 = "/ott1"
SLASH_OTTONEUI2 = "/oui"
SlashCmdList.OTTONEUI = function(msg)
    if InCombatLockdown() then
        print(CHAT_ERROR .. "Can't run while in combat.")
        return
    end

    local cmd = type(msg) == "string" and msg:match("^%s*(%S+)") or ""
    if cmd:lower() == "load" then
        if not C_AddOns.IsAddOnLoaded("ott1UI_Loader") then
            local loaded, reason = C_AddOns.LoadAddOn("ott1UI_Loader")
            if not loaded then
                print(CHAT_ERROR .. "Couldn't load ott1UI_Loader (" .. tostring(reason) .. "). Is the folder installed and enabled?")
                return
            end
        end
        if ott1UI.LoadProfiles then
            ott1UI:LoadProfiles()
        end
        return
    end

    if not C_AddOns.IsAddOnLoaded("ott1UI_Installer") then
        local loaded, reason = C_AddOns.LoadAddOn("ott1UI_Installer")
        if not loaded then
            print(CHAT_ERROR .. "Couldn't load ott1UI_Installer (" .. tostring(reason) .. "). Is the folder installed and enabled?")
            return
        end
    end
    ott1UI:ToggleGUI()
end

-- Temporary cleanup command: opens a confirmation before clearing CDM layouts.
SLASH_OTT1NUKE1 = "/nuke"
SlashCmdList.OTT1NUKE = function()
    if InCombatLockdown() then
        print(CHAT_ERROR .. "Can't delete Cooldown Manager layouts in combat.")
        return
    end
    if ShowCDMNukePopup then ShowCDMNukePopup() end
end

-----------------------------------------------------------
-- Ask once per class when its ott1UI CDM layouts are missing.
-----------------------------------------------------------
local CDM_SPEC_NAMES = {
    DEATHKNIGHT = { "Blood", "Frost", "Unholy" },
    DEMONHUNTER = { "Havoc", "Vengeance", "Devourer" },
    DRUID = { "Balance", "Feral", "Guardian", "Restoration" },
    EVOKER = { "Devastation", "Preservation", "Augmentation" },
    HUNTER = { "BeastMastery", "Marksmanship", "Survival" },
    MAGE = { "Arcane", "Fire", "Frost" },
    MONK = { "Brewmaster", "Mistweaver", "Windwalker" },
    PALADIN = { "Holy", "Protection", "Retribution" },
    PRIEST = { "Discipline", "Holy", "Shadow" },
    ROGUE = { "Assassination", "Outlaw", "Subtlety" },
    SHAMAN = { "Elemental", "Enhancement", "Restoration" },
    WARLOCK = { "Affliction", "Demonology", "Destruction" },
    WARRIOR = { "Arms", "Fury", "Protection" },
}
local CDM_CLASS_IDS = {
    WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5,
    DEATHKNIGHT = 6, SHAMAN = 7, MAGE = 8, WARLOCK = 9, MONK = 10,
    DRUID = 11, DEMONHUNTER = 12, EVOKER = 13,
}

local function LoadCooldownViewerManager()
    if not (C_AddOns and C_AddOns.LoadAddOn) then return nil end
    if not C_AddOns.IsAddOnLoaded("Blizzard_CooldownViewer") then
        local loaded = C_AddOns.LoadAddOn("Blizzard_CooldownViewer")
        if not loaded then return nil end
    end
    local settings = _G.CooldownViewerSettings
    return settings and settings.GetLayoutManager and settings:GetLayoutManager()
end

local function HasAllOtt1LayoutsForClass(classToken, manager)
    local names = CDM_SPEC_NAMES[classToken]
    local classID = CDM_CLASS_IDS[classToken]
    if not (names and classID and manager and manager.GetLayoutByName) then return nil end
    for specIndex, specName in ipairs(names) do
        local tag = classID * 10 + specIndex
        if not manager:GetLayoutByName("ott1UI " .. specName, tag) then
            return false
        end
    end
    return true
end

local CDM_MISSING_TEXT = "|cFF3FC7EBott1|r|cFFFFFFFFUI|r Cooldown Manager layouts missing for %s. Import them?"
local CDM_POPUP_FONT = [[Interface\AddOns\ott1UI\Media\Fonts\Expressway.TTF]]
local CDM_POPUP_FAIL_SOUND = [[Interface\AddOns\ott1UI\Media\Sounds\OhNo.ogg]]
local CDM_POPUP_ACCENT = { 0.247, 0.780, 0.922 }

local function CreateCDMPopupButton(parent, label, onClick)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(120, 24)
    button:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    button:SetBackdropColor(0.12, 0.12, 0.12, 1)
    button:SetBackdropBorderColor(0, 0, 0, 1)

    button.label = button:CreateFontString(nil, "OVERLAY")
    button.label:SetFont(CDM_POPUP_FONT, 14, "THINOUTLINE")
    button.label:SetTextColor(1, 1, 1)
    button.label:SetText(label)
    button.label:SetPoint("CENTER")

    button:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(CDM_POPUP_ACCENT[1], CDM_POPUP_ACCENT[2], CDM_POPUP_ACCENT[3], 1)
    end)
    button:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(0, 0, 0, 1)
    end)
    button:SetScript("OnClick", onClick)
    return button
end

local function ShowCDMMissingPopup(classToken, coloredClass)
    local frame = _G.Ott1CDMMissingFrame
    if not frame then
        frame = CreateFrame("Frame", "Ott1CDMMissingFrame", UIParent, "BackdropTemplate")
        frame:SetSize(460, 132)
        frame:SetFrameStrata("DIALOG")
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
        frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        frame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            edgeSize = 1,
        })
        frame:SetBackdropColor(0.05, 0.05, 0.05, 0.8)
        frame:SetBackdropBorderColor(0, 0, 0, 1)

        frame.message = frame:CreateFontString(nil, "OVERLAY")
        frame.message:SetFont(CDM_POPUP_FONT, 16, "THINOUTLINE")
        frame.message:SetTextColor(1, 1, 1)
        frame.message:SetJustifyH("CENTER")
        frame.message:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -18)
        frame.message:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -20, -18)
        frame.message:SetHeight(58)

        frame.yesButton = CreateCDMPopupButton(frame, "Yes", function()
            local selectedClass = frame.classToken
            local addonLoaded = C_AddOns.IsAddOnLoaded("ott1UI_Installer")
            if not addonLoaded then addonLoaded = C_AddOns.LoadAddOn("ott1UI_Installer") end
            if not addonLoaded or not ott1UI.ImportCooldownManager then
                print(CHAT_ERROR .. "Could not load the Cooldown Manager importer.")
                PlaySoundFile(CDM_POPUP_FAIL_SOUND, "Master")
                return
            end
            local ok = ott1UI:ImportCooldownManager(selectedClass)
            if ok then
                PlaySound(888)
                frame:Hide()
            else
                PlaySoundFile(CDM_POPUP_FAIL_SOUND, "Master")
            end
        end)
        frame.yesButton:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 34, 16)

        frame.noButton = CreateCDMPopupButton(frame, "No", function()
            ott1UIDB = ott1UIDB or {}
            ott1UIDB.cdmDeclined = ott1UIDB.cdmDeclined or {}
            ott1UIDB.cdmDeclined[frame.classToken] = true
            frame:Hide()
        end)
        frame.noButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -34, 16)

    end

    frame.classToken = classToken
    frame.message:SetText(CDM_MISSING_TEXT:format(coloredClass))
    frame.yesButton:Show()
    frame.noButton:Show()
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 18)
    frame:Show()

    frame.ott1PulseID = (frame.ott1PulseID or 0) + 1
    local pulseID = frame.ott1PulseID
    local pulseElapsed = 0
    local pulseDuration = 2.24 -- Two smooth pulses, each four times slower than before.
    frame:SetScript("OnUpdate", function(self, elapsed)
        if self.ott1PulseID ~= pulseID then return end
        pulseElapsed = math.min(pulseElapsed + elapsed, pulseDuration)
        local progress = pulseElapsed / pulseDuration
        local brightness = (1 - math.cos(progress * math.pi * 4)) / 2
        local color = 0.05 + (0.95 * brightness)
        self:SetBackdropColor(color, color, color, 0.8)
        if progress >= 1 then
            self:SetBackdropColor(0.05, 0.05, 0.05, 0.8)
            self:SetScript("OnUpdate", nil)
        end
    end)
end

local function DeleteAllCooldownLayouts()
    local manager = LoadCooldownViewerManager()
    if not (manager and manager.EnumerateLayouts and manager.RemoveLayout and manager.SaveLayouts) then
        print(CHAT_ERROR .. "Cooldown Manager layout APIs are unavailable.")
        return false
    end

    local removeIDs = {}
    for layoutID in manager:EnumerateLayouts() do
        removeIDs[#removeIDs + 1] = layoutID
    end
    for _, layoutID in ipairs(removeIDs) do
        manager:RemoveLayout(layoutID)
    end
    if manager.SwitchToBestLayoutForSpec then
        manager:SwitchToBestLayoutForSpec()
    end
    pcall(manager.SaveLayouts, manager)
    if type(_G.ott1UIDB) == "table" then
        _G.ott1UIDB.cdmDeclined = nil
    end
    print(CHAT_SUCCESS .. "Removed " .. #removeIDs .. " Cooldown Manager layout(s).")
    return true
end

ShowCDMNukePopup = function()
    local frame = _G.Ott1CDMNukeConfirmFrame
    if not frame then
        frame = CreateFrame("Frame", "Ott1CDMNukeConfirmFrame", UIParent, "BackdropTemplate")
        frame:SetSize(460, 132)
        frame:SetFrameStrata("DIALOG")
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
        frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        frame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            edgeSize = 1,
        })
        frame:SetBackdropColor(0.05, 0.05, 0.05, 0.8)
        frame:SetBackdropBorderColor(0, 0, 0, 1)

        frame.message = frame:CreateFontString(nil, "OVERLAY")
        frame.message:SetFont(CDM_POPUP_FONT, 16, "THINOUTLINE")
        frame.message:SetTextColor(1, 1, 1)
        frame.message:SetJustifyH("CENTER")
        frame.message:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -18)
        frame.message:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -20, -18)
        frame.message:SetHeight(58)
        frame.message:SetText("|cFFCE2525Warning:|r are you sure you want to delete all Cooldown Manager layouts?")

        frame.yesButton = CreateCDMPopupButton(frame, "Yes", function()
            frame:Hide()
            DeleteAllCooldownLayouts()
        end)
        frame.yesButton:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 34, 16)

        frame.noButton = CreateCDMPopupButton(frame, "No", function()
            frame:Hide()
        end)
        frame.noButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -34, 16)
    end
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 18)
    frame:Show()
end

local cdmPromptFrame = CreateFrame("Frame")
cdmPromptFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
cdmPromptFrame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_ENTERING_WORLD")
    local function CheckForMissingLayouts()
        if InCombatLockdown() then
            self:RegisterEvent("PLAYER_REGEN_ENABLED")
            self:SetScript("OnEvent", function(frame)
                frame:UnregisterEvent("PLAYER_REGEN_ENABLED")
                frame:SetScript("OnEvent", nil)
                CheckForMissingLayouts()
            end)
            return
        end
        local _, classToken = UnitClass("player")
        if not classToken or not CDM_SPEC_NAMES[classToken] then return end
        ott1UIDB = ott1UIDB or {}
        if ott1UIDB.cdmDeclined and ott1UIDB.cdmDeclined[classToken] then return end
        local manager = LoadCooldownViewerManager()
        local complete = HasAllOtt1LayoutsForClass(classToken, manager)
        if complete == false then
            if _G.Ott1CDMMissingFrame and _G.Ott1CDMMissingFrame:IsShown() then return end
            local className = UnitClass("player")
            local classColor = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken]
            local colorCode
            if classColor and classColor.colorStr then
                colorCode = classColor.colorStr
            elseif classColor then
                colorCode = string.format("FF%02X%02X%02X",
                    math.floor(classColor.r * 255 + 0.5),
                    math.floor(classColor.g * 255 + 0.5),
                    math.floor(classColor.b * 255 + 0.5))
            end
            local coloredClass = colorCode and ("|c" .. colorCode .. className .. "|r") or className
            ShowCDMMissingPopup(classToken, coloredClass)
        end
    end
    if C_Timer and C_Timer.After then C_Timer.After(3, CheckForMissingLayouts) else CheckForMissingLayouts() end
end)

-----------------------------------------------------------
-- EllesmereUI post-reload switch + save overwrite guards
-----------------------------------------------------------
local suppressOTT1SaveUntil = 0
local SAVE_GUARD_DURATION = 60

local function GetEllesmereDB()
    local EUI = _G.EllesmereUI
    if type(EUI) == "table" and type(EUI.GetProfilesDB) == "function" then
        local ok, db = pcall(EUI.GetProfilesDB, EUI)
        if ok and type(db) == "table" then
            return EUI, db
        end
    end
    return EUI, _G.EllesmereUIDB
end

local function BlockOTT1Save(profileName)
    if not (GetTime and GetTime() <= suppressOTT1SaveUntil) then
        return false
    end

    if profileName == nil or profileName == "ott1" or profileName == "ott1UI" then
        return true
    end

    local _, db = GetEllesmereDB()
    if type(db) == "table" and (db.activeProfile == "ott1" or db.activeProfile == "ott1UI") then
        return true
    end

    return false
end

local function HookEUISaveGuards()
    local EUI = _G.EllesmereUI
    if type(EUI) ~= "table" or EUI._ott1SaveGuarded then
        return
    end
    EUI._ott1SaveGuarded = true

    if type(EUI.AutoSaveActiveProfile) == "function" then
        local origAutoSave = EUI.AutoSaveActiveProfile
        EUI.AutoSaveActiveProfile = function(self, ...)
            if BlockOTT1Save() then
                return
            end
            return origAutoSave(self, ...)
        end
    end

    if type(EUI.SaveCurrentAsProfile) == "function" then
        local origSaveAs = EUI.SaveCurrentAsProfile
        EUI.SaveCurrentAsProfile = function(self, targetName, ...)
            if BlockOTT1Save(targetName) then
                return
            end
            return origSaveAs(self, targetName, ...)
        end
    end

    if type(EUI.SyncModuleToProfiles) == "function" then
        local origSyncToProfiles = EUI.SyncModuleToProfiles
        EUI.SyncModuleToProfiles = function(self, ...)
            if BlockOTT1Save() then
                return
            end
            return origSyncToProfiles(self, ...)
        end
    end

    if type(EUI.SaveBarPosition) == "function" then
        local origSaveBarPos = EUI.SaveBarPosition
        EUI.SaveBarPosition = function(self, ...)
            if BlockOTT1Save() then
                return
            end
            return origSaveBarPos(self, ...)
        end
    end
end

local pendingTarget      -- profile queued by /oui load, kept until verified after login
local appliedEarly = false  -- true if SwitchProfile succeeded before PLAYER_LOGIN

local function GetEUIProfile(EUI, db, name)
    return type(db.profiles) == "table" and db.profiles[name] ~= nil
end

-- Switch EllesmereUI to `target`. SwitchProfile also re-points every module's
-- live db.profile table; setting db.activeProfile alone would leave the modules
-- running on the old profile this session.
local function ApplyEUIProfile(target, refresh)
    local EUI, db = GetEllesmereDB()
    if type(EUI) ~= "table" or type(db) ~= "table" or not GetEUIProfile(EUI, db, target) then
        return false
    end

    suppressOTT1SaveUntil = (GetTime and GetTime() or 0) + SAVE_GUARD_DURATION

    local ok = false
    if type(EUI.SwitchProfile) == "function" then
        ok = pcall(EUI.SwitchProfile, target)
    end
    if not ok or db.activeProfile ~= target then
        db.activeProfile = target
        ok = false
    end

    if refresh and type(EUI.RefreshAllAddons) == "function" then
        pcall(EUI.RefreshAllAddons)
    end
    return ok
end

-- Early pass (ADDON_LOADED of ott1UI): runs before EllesmereUI's PLAYER_LOGIN
-- pre-seed and module OnEnable calls, the same point EUI uses for spec profiles.
local function ConsumePendingEUIProfile()
    HookEUISaveGuards()

    local db = select(2, GetEllesmereDB())
    if type(db) ~= "table" or type(_G.ott1UIDB) ~= "table" then
        return
    end

    local target = _G.ott1UIDB.pendingEUIProfile
    if type(target) ~= "string" then
        return
    end

    pendingTarget = target
    appliedEarly = ApplyEUIProfile(target, false)
end

-- Late pass (after login): finish or redo the switch if the early one could not
-- run or something (e.g. a spec->profile assignment) moved it elsewhere.
local function VerifyPendingEUIProfile()
    if not pendingTarget then
        return
    end
    local target = pendingTarget
    pendingTarget = nil
    if type(_G.ott1UIDB) == "table" then
        _G.ott1UIDB.pendingEUIProfile = nil
    end

    local _, db = GetEllesmereDB()
    if type(db) ~= "table" then
        return
    end

    if not appliedEarly or db.activeProfile ~= target then
        ApplyEUIProfile(target, true)
    end
end

local euiPostLoadFrame = CreateFrame("Frame")
euiPostLoadFrame:RegisterEvent("ADDON_LOADED")
euiPostLoadFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
euiPostLoadFrame:SetScript("OnEvent", function(self, event, addonName)
    if event == "ADDON_LOADED" then
        if addonName ~= "ott1UI" then
            return
        end
        self:UnregisterEvent("ADDON_LOADED")
        ott1UIDB = ott1UIDB or {}
        ConsumePendingEUIProfile()
    else
        -- EllesmereUI's own spec handler also runs on this event; wait a moment
        -- so it has settled before verifying.
        if C_Timer and C_Timer.After then
            C_Timer.After(2, VerifyPendingEUIProfile)
        else
            VerifyPendingEUIProfile()
        end
    end
end)
