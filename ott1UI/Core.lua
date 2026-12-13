-- ott1UI core: registers the slash commands and applies the queued EllesmereUI
-- profile after /oui load reloads the UI.
-- ott1UI_Installer and ott1UI_Loader are LoadOnDemand and are only loaded
-- when /ott1 or /oui (or /oui load) is typed.
ott1UI = ott1UI or {}

SLASH_OTTONEUI1 = "/ott1"
SLASH_OTTONEUI2 = "/oui"
SlashCmdList.OTTONEUI = function(msg)
    if InCombatLockdown() then
        print("|cFF3FC7EBott1:|r Can't run while in combat.")
        return
    end

    local cmd = type(msg) == "string" and msg:match("^%s*(%S+)") or ""
    if cmd:lower() == "load" then
        if not C_AddOns.IsAddOnLoaded("ott1UI_Loader") then
            local loaded, reason = C_AddOns.LoadAddOn("ott1UI_Loader")
            if not loaded then
                print("|cFFFF0000ott1:|r Couldn't load ott1UI_Loader (" .. tostring(reason) .. "). Is the folder installed and enabled?")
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
            print("|cFFFF0000ott1:|r Couldn't load ott1UI_Installer (" .. tostring(reason) .. "). Is the folder installed and enabled?")
            return
        end
    end
    ott1UI:ToggleGUI()
end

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
