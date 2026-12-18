local ott1 = ott1UI or {}
ott1UI = ott1

local PROFILE = "ott1UI"
local OWNER_BATTLETAG = "ott1#21442"
local PREFIX = "|cFF3FC7EBott1|rUI: "
local ERR = "|cFFFF0000ott1|rUI: "

local function IsLoaded(addon)
    return addon and C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(addon)
end

local function IsOwner()
    if ott1.IsOwner then
        return ott1:IsOwner()
    end
    if not _G.BNGetInfo then
        return false
    end
    local _, battleTag = BNGetInfo()
    return type(battleTag) == "string" and battleTag:lower() == OWNER_BATTLETAG:lower()
end

local function GetPlayerProfileKey()
    local name = UnitName("player")
    local realm = GetRealmName()
    if name and realm and realm ~= "" then
        return name .. " - " .. realm
    end
    return name
end

-----------------------------------------------------------
-- 1. BigWigs (select existing "ott1UI" profile)
-----------------------------------------------------------
local function SelectBigWigsProfile()
    if not IsLoaded("BigWigs") then return end

    local db = _G.BigWigs3DB
    local playerKey = GetPlayerProfileKey()
    if type(db) == "table" and playerKey then
        db.profileKeys = db.profileKeys or {}
        db.profileKeys[playerKey] = PROFILE
        DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "BigWigs profile set to '" .. PROFILE .. "'.")
    end
end

-----------------------------------------------------------
-- 2. Northern Sky Raid Tools (select existing "ott1UI" profile)
-----------------------------------------------------------
local function SelectNSRTProfile()
    if not IsLoaded("NorthernSkyRaidTools") then return end

    local exists = (_G.NSAPI and NSAPI.ProfileExists and NSAPI:ProfileExists(PROFILE))
        or (type(_G.NSRT) == "table" and type(_G.NSRT.Profiles) == "table" and _G.NSRT.Profiles[PROFILE] ~= nil)

    if not exists then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "NSRT profile '" .. PROFILE .. "' not found—skipping.")
        return
    end

    if type(_G.NSRT) == "table" and type(_G.NSRT.ProfileKeys) == "table" then
        _G.NSRT.MainProfile = PROFILE
        local playerKey = GetPlayerProfileKey()
        if playerKey then
            _G.NSRT.ProfileKeys[playerKey] = PROFILE
        end
    end

    if _G.NSAPI and NSAPI.SetProfile then
        pcall(NSAPI.SetProfile, NSAPI, PROFILE)
    end

    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "NSRT profile set to '" .. PROFILE .. "'.")
end

-----------------------------------------------------------
-- 3. Blizzard Edit Mode (activate existing "ott1UI" layout)
-----------------------------------------------------------
local function SelectEditModeLayout()
    if not (_G.C_EditMode and C_EditMode.GetLayouts and C_EditMode.SetActiveLayout) then
        return
    end

    local layoutData = C_EditMode.GetLayouts()
    if type(layoutData) ~= "table" or type(layoutData.layouts) ~= "table" then
        return
    end

    local targetCustomIndex
    for idx, layout in ipairs(layoutData.layouts) do
        if layout and layout.layoutName == PROFILE then
            targetCustomIndex = idx
            break
        end
    end

    if not targetCustomIndex then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Edit Mode layout '" .. PROFILE .. "' not found—skipping.")
        return
    end

    local presetCount = (Enum and Enum.EditModePresetLayoutsMeta and Enum.EditModePresetLayoutsMeta.NumValues) or 2
    local activeIndex = presetCount + targetCustomIndex

    layoutData.activeLayout = activeIndex
    if C_EditMode.SaveLayouts then
        pcall(C_EditMode.SaveLayouts, layoutData)
    end
    local setOk = pcall(C_EditMode.SetActiveLayout, activeIndex)
    if setOk then
        DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "Edit Mode layout set to '" .. PROFILE .. "'.")
    else
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Could not activate Edit Mode layout '" .. PROFILE .. "'.")
    end
end

-----------------------------------------------------------
-- 3b. Blizzard Cooldown Manager (select existing spec layout)
-----------------------------------------------------------
local CDM_CLASS_IDS = {
    WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5,
    DEATHKNIGHT = 6, SHAMAN = 7, MAGE = 8, WARLOCK = 9, MONK = 10,
    DRUID = 11, DEMONHUNTER = 12, EVOKER = 13,
}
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

local function SelectCooldownManagerLayout()
    local _, class = UnitClass("player")
    local specIndex = C_SpecializationInfo and C_SpecializationInfo.GetSpecialization and C_SpecializationInfo.GetSpecialization()
    if not (specIndex and specIndex > 0) and GetSpecialization then
        specIndex = GetSpecialization()
    end
    local names = class and CDM_SPEC_NAMES[class]
    local specName = names and specIndex and names[specIndex]
    if not specName then return end

    if not (C_AddOns and C_AddOns.LoadAddOn) then return end
    if not C_AddOns.IsAddOnLoaded("Blizzard_CooldownViewer") then
        local loaded = C_AddOns.LoadAddOn("Blizzard_CooldownViewer")
        if not loaded then return end
    end

    local settings = _G.CooldownViewerSettings
    local manager = settings and settings.GetLayoutManager and settings:GetLayoutManager()
    if not (manager and manager.GetLayoutByName and manager.SetActiveLayout) then return end

    -- Same spec tag the importer writes onto each Blizzard layout.
    local classID = CDM_CLASS_IDS[class]
    local importedTag = classID and (classID * 10 + specIndex)
    local layoutName = "ott1UI " .. specName
    local layout = importedTag and manager:GetLayoutByName(layoutName, importedTag)
    if not layout then
        local specTag = _G.CooldownViewerUtil and CooldownViewerUtil.GetCurrentClassAndSpecTag
            and CooldownViewerUtil.GetCurrentClassAndSpecTag()
        if specTag and specTag ~= importedTag then
            layout = manager:GetLayoutByName(layoutName, specTag)
        end
    end
    if not layout and manager.EnumerateLayouts then
        for _, existing in manager:EnumerateLayouts() do
            if type(existing) == "table" and existing.layoutName == layoutName then
                layout = existing
                break
            end
        end
    end
    if not layout then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Cooldown Manager layout '" .. layoutName .. "' not found; skipping.")
        return
    end
    local ok, result = pcall(manager.SetActiveLayout, manager, layout)
    if ok and result then
        if manager.SaveLayouts then
            pcall(manager.SaveLayouts, manager)
        end
        DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "Cooldown Manager layout set to 'ott1UI " .. specName .. "'.")
    end
end

-----------------------------------------------------------
-- 4. Baganator (select existing "ott1UI" profile without overwriting)
-----------------------------------------------------------
local function SelectBaganatorProfile()
    if not IsLoaded("Baganator") then return end

    local function FindDialog()
        for k, v in pairs(_G) do
            if type(k) == "string" and k:match("^BaganatorCustomiseDialogFrame")
                and type(v) == "table" and type(v.Views) == "table" then
                return v
            end
        end
    end

    local dialog = FindDialog()
    if not dialog and _G.Baganator and Baganator.CallbackRegistry then
        pcall(Baganator.CallbackRegistry.TriggerEvent, Baganator.CallbackRegistry, "ShowCustomise")
        dialog = FindDialog()
        if dialog and dialog:IsShown() then
            dialog:Hide()
        end
    end

    local generalView = dialog and dialog.Views and dialog.Views[1]
    local dropdown
    if generalView and generalView.GetChildren then
        for _, child in ipairs({ generalView:GetChildren() }) do
            if child.DropDown and child.SetValue == nil and type(child.DropDown.menuGenerator) == "function" then
                dropdown = child.DropDown
                break
            end
        end
    end

    if not dropdown then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Could not access Baganator profile switcher—skipping.")
        return
    end

    local alreadyActive = false
    local selectProfile
    local fakeBtn = { AddInitializer = function() end }
    local fakeRoot = {
        CreateRadio = function(_, label, isSelected, onSelect)
            if label == PROFILE then
                alreadyActive = type(isSelected) == "function" and isSelected() or false
                selectProfile = onSelect
            end
            return fakeBtn
        end,
        CreateButton = function()
            return fakeBtn
        end,
    }

    local genOk = pcall(dropdown.menuGenerator, dropdown, fakeRoot)
    if not genOk then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Could not read Baganator profiles—skipping.")
        return
    end

    if type(selectProfile) ~= "function" then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Baganator profile '" .. PROFILE .. "' not found—skipping.")
        return
    end

    if alreadyActive then
        DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "Baganator already using '" .. PROFILE .. "'.")
        return
    end

    local switchOk, switchErr = pcall(selectProfile)
    if not switchOk then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Baganator profile switch failed: " .. tostring(switchErr))
        return
    end

    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "Baganator profile set to '" .. PROFILE .. "'.")
end

-----------------------------------------------------------
-- 5. EllesmereUI (apply on next load so logout save never overwrites target)
-----------------------------------------------------------
ott1UIDB = ott1UIDB or {}

local function SelectEUIProfile()
    if not IsLoaded("EllesmereUI") then return end

    local EUI = _G.EllesmereUI
    local db
    if type(EUI) == "table" and type(EUI.GetProfilesDB) == "function" then
        local ok, res = pcall(EUI.GetProfilesDB)
        if ok and type(res) == "table" then
            db = res
        end
    end
    db = db or _G.EllesmereUIDB

    if type(db) ~= "table" or type(db.profiles) ~= "table" then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "EllesmereUI profile database not found—skipping.")
        return
    end

    -- The EllesmereUI profile is named "ott1". "ott1UI" is a different name and is not used.
    local targetProfile
    if db.profiles["ott1"] ~= nil then
        targetProfile = "ott1"
    else
        for name in pairs(db.profiles) do
            if type(name) == "string" and name:lower() == "ott1" then
                targetProfile = name
                break
            end
        end
    end

    if not targetProfile then
        local names = {}
        for name in pairs(db.profiles) do
            names[#names + 1] = tostring(name)
        end
        table.sort(names)
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "No 'ott1' EllesmereUI profile found (have: "
            .. (#names > 0 and table.concat(names, ", ") or "none") .. ")—skipping.")
        return
    end

    ott1UIDB = ott1UIDB or {}
    if db.activeProfile == targetProfile then
        ott1UIDB.pendingEUIProfile = nil
        DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "EllesmereUI already using '" .. targetProfile .. "'.")
        return
    end

    -- Queue the switch; ott1UI\Core.lua applies it on the next load, before
    -- the spec handler can move it, and again if that handler runs late.
    ott1UIDB.pendingEUIProfile = targetProfile
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "EllesmereUI profile queued for '" .. targetProfile .. "' on reload.")
end
-----------------------------------------------------------
-- 6. Myslot (owner-only: load existing "ott1UI_<CLASS>" profile)
-----------------------------------------------------------
local function LoadMyslotProfile()
    if not IsOwner() then
        return false
    end

    if not IsLoaded("Myslot") or not (SlashCmdList and SlashCmdList.MYSLOT) then
        return false
    end

    local _, class = UnitClass("player")
    if not class then
        return false
    end

    local profileName = PROFILE .. "_" .. class

    -- Check existing saved MyslotExports first so any custom tweaks are preserved
    local hasExport = false
    if type(_G.MyslotExports) == "table" and type(_G.MyslotExports.exports) == "table" then
        for _, entry in ipairs(_G.MyslotExports.exports) do
            if entry and entry.name == profileName and entry.value then
                hasExport = true
                break
            end
        end
    end

    -- Fallback: if this is a brand-new alt and MyslotExports doesn't have the entry yet,
    -- seed it from ott1.Strings.Myslot[class] if available
    if not hasExport then
        local myslotStrings = ott1.Strings and ott1.Strings.Myslot
        local rawValue = type(myslotStrings) == "table" and myslotStrings[class]
        if rawValue then
            _G.MyslotExports = _G.MyslotExports or {}
            _G.MyslotExports.exports = _G.MyslotExports.exports or {}
            table.insert(_G.MyslotExports.exports, { name = profileName, value = rawValue })
            hasExport = true
        end
    end

    if not hasExport then
        return false
    end

    SlashCmdList.MYSLOT("load " .. profileName)
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "Myslot profile '" .. profileName .. "' loaded.")
    return true
end

-----------------------------------------------------------
-- Run all profile selections and reload
-----------------------------------------------------------
local function DoReload()
    if C_UI and C_UI.Reload then
        C_UI.Reload()
    else
        ReloadUI()
    end
end

function ott1:LoadProfiles(opts)
    if InCombatLockdown() then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Cannot switch profiles or reload during combat.")
        return
    end

    local function Step(label, fn)
        local ok, res = pcall(fn)
        if not ok then
            DEFAULT_CHAT_FRAME:AddMessage(ERR .. label .. " step failed: " .. tostring(res))
        end
        return ok and res
    end

    Step("BigWigs", SelectBigWigsProfile)
    Step("NSRT", SelectNSRTProfile)
    Step("Edit Mode", SelectEditModeLayout)
    Step("Cooldown Manager", SelectCooldownManagerLayout)
    Step("Baganator", SelectBaganatorProfile)
    Step("EllesmereUI", SelectEUIProfile)

    local loadedMyslot = Step("Myslot", LoadMyslotProfile)
    -- The alt-setup Yes button reloads itself with a secure /reload.
    -- Calling C_UI.Reload here as well is blocked once a profile step has used pcall.
    if type(opts) == "table" and opts.skipReload then
        return
    end
    if loadedMyslot and C_Timer and C_Timer.After then
        -- Give Myslot a short moment to finish applying action bars/binds before reloading
        C_Timer.After(1.5, DoReload)
    else
        DoReload()
    end
end
