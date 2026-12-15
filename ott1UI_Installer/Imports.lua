-- ott1UI profile imports.
local ott1 = ott1UI
local PROFILE = "ott1UI"
local PREFIX = "|cFF3FC7EBott1|rUI: "
local ERR = "|cFFFF0000ott1|rUI: "

local function IsLoaded(addon)
    return addon and C_AddOns.IsAddOnLoaded(addon)
end

local function CanImport(label, addon)
    if InCombatLockdown() then
        print(ERR .. "Can't import " .. label .. " in combat.")
        return false
    end
    if addon and not IsLoaded(addon) then
        print(ERR .. label .. " isn't loaded, skipping.")
        return false
    end
    return true
end

local function DeepMerge(dst, src)
    if type(src) ~= "table" then
        return src
    end
    if type(dst) ~= "table" then
        dst = {}
    end
    for k, v in pairs(src) do
        if type(v) == "table" then
            dst[k] = DeepMerge(dst[k], v)
        else
            dst[k] = v
        end
    end
    return dst
end

local function GetPlayerProfileKey()
    local name = UnitName("player")
    local realm = GetRealmName()
    if name and realm and realm ~= "" then
        return name .. " - " .. realm
    end
    return name
end

local OWNER_BATTLETAG = "ott1#21442" -- Replace with your exact BattleTag (case-insensitive)

function ott1:IsOwner()
    if not _G.BNGetInfo then
        return false
    end
    local _, battleTag = BNGetInfo()
    return type(battleTag) == "string" and battleTag:lower() == OWNER_BATTLETAG:lower()
end

-----------------------------------------------------------
-- EllesmereUI (module check + auto-enable + reload)
-----------------------------------------------------------
local EUI_REQUIRED_MODULES = {
    { label = "Action Bars", addon = "EllesmereUIActionBars" },
    { label = "AuraBuff Reminders", addon = "EllesmereUIAuraBuffReminders" },
    { label = "Blizzard Skins+", addon = "EllesmereUIBlizzardSkin" },
    { label = "Chat", addon = "EllesmereUIChat" },
    { label = "Cooldown Manager", addon = "EllesmereUICooldownManager" },
    { label = "Damage Meters", addon = "EllesmereUIDamageMeters" },
    { label = "Group Finder", addon = "EllesmereUIGroupFinder" },
    { label = "Minimap", addon = "EllesmereUIMinimap" },
    { label = "Mythic+ Tools", addon = "EllesmereUIMythicTimer" },
    { label = "Nameplates", addon = "EllesmereUINameplates" },
    { label = "Quality of Life", addon = "EllesmereUIQoL" },
    { label = "Quest Tracker", addon = "EllesmereUIQuestTracker" },
    { label = "Raid & Party Frames", addon = "EllesmereUIRaidFrames" },
    { label = "Resource Bars", addon = "EllesmereUIResourceBars" },
    { label = "Unit Frames", addon = "EllesmereUIUnitFrames" },
}


local function IsModuleReady(addon)
    if not addon or not C_AddOns then
        return false
    end
    if C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(addon) then
        return true
    end
    -- If the addon is enabled and loadable on demand, try loading it before flagging it missing
    if C_AddOns.IsAddOnLoadable and C_AddOns.LoadAddOn then
        local loadable = C_AddOns.IsAddOnLoadable(addon)
        if loadable then
            pcall(C_AddOns.LoadAddOn, addon)
            if C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(addon) then
                return true
            end
        end
    end
    return false
end

local function GetMissingEUIModules()
    local missing = {}
    for _, mod in ipairs(EUI_REQUIRED_MODULES) do
        if not IsModuleReady(mod.addon) then
            table.insert(missing, {
                label = mod.label,
                addon = mod.addon,
            })
        end
    end
    return missing
end

StaticPopupDialogs["OTT1UI_EUI_MISSING_MODULES"] = {
    text = "ott1UI: The following required addons/modules are not loaded:\n\n|cFFFFD100%s|r\n\nEnable them and reload the UI?",
    button1 = "Enable addons",
    button2 = CANCEL,
    OnAccept = function(_, missingList)
        if type(missingList) == "table" then
            local playerName = UnitName("player")
            for _, item in ipairs(missingList) do
                if item.addon and C_AddOns.EnableAddOn then
                    C_AddOns.EnableAddOn(item.addon, playerName)
                end
            end
        end
        if C_UI and C_UI.Reload then
            C_UI.Reload()
        else
            ReloadUI()
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

function ott1:ImportEUI()
    if not CanImport("EllesmereUI", "EllesmereUI") then
        return false
    end

    local missingModules = GetMissingEUIModules()
    if #missingModules > 0 then
        local displayLines = {}
        for _, item in ipairs(missingModules) do
            table.insert(displayLines, item.addon .. " (" .. item.label .. ")")
        end
        local listText = table.concat(displayLines, "\n")
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Missing required addons/modules: " .. table.concat(displayLines, ", "))
        StaticPopup_Show("OTT1UI_EUI_MISSING_MODULES", listText, nil, missingModules)
        return false
    end

    local EUI = _G.EllesmereUI
    if not (EUI and EUI.DecodeImportString and EUI.ImportFullAccountData) then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "This EllesmereUI version is missing ImportFullAccountData. Update EllesmereUI.")
        return false
    end

    local importStr = self.Strings and (self.Strings.EUI or self.Strings.EllesmereUI)
    if not importStr or importStr == "" then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "EllesmereUI import string is missing.")
        return false
    end

    local decoded = EUI.DecodeImportString(importStr)
    if type(decoded) ~= "table" or decoded.type ~= "fullaccount" then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Invalid EllesmereUI full-account export string.")
        return false
    end

    -- Pass the decoded fullaccount payload (or fallback to raw string if expected)
    local callOk, ok, err = pcall(EUI.ImportFullAccountData, decoded)
    if not callOk then
        callOk, ok, err = pcall(EUI.ImportFullAccountData, importStr)
    end

    if not callOk then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "EllesmereUI import errored: " .. tostring(ok))
        return false
    end

    if ok == false then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "EllesmereUI import failed: " .. tostring(err))
        return false
    end

    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "EllesmereUI full account profile imported. Reload to apply it.")
    return true
end

ott1.ImportEllesmereUI = ott1.ImportEUI

-----------------------------------------------------------
-- Baganator (via Baganator.API.ImportString, overwrites "ott1UI")
-----------------------------------------------------------
function ott1:ImportBaganator()
    if not CanImport("Baganator") then
        return false
    end

    if not IsLoaded("Baganator") then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Baganator isn't loaded. Enable it and reload before importing again.")
        return false
    end

    if not IsLoaded("Syndicator") then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Syndicator isn't loaded. Enable it and reload before importing again.")
        return false
    end

    if not (_G.Baganator and Baganator.API and Baganator.API.ImportString) then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "This Baganator version is missing Baganator.API.ImportString. Update Baganator.")
        return false
    end

    local importStr = self.Strings and self.Strings.Baganator
    if not importStr or importStr == "" then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Baganator import string is missing.")
        return false
    end

    local ok, err = pcall(Baganator.API.ImportString, importStr, PROFILE)
    if not ok then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Baganator import failed: " .. tostring(err))
        return false
    end

    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "Baganator profile '" .. PROFILE .. "' imported and applied.")
    return true
end

-----------------------------------------------------------
-- BigWigs (direct SavedVariables table injection)
-----------------------------------------------------------
function ott1:ImportBigWigs()
    if not CanImport("BigWigs", "BigWigs") then
        return false
    end

    local bwData = self.BigWigsData
    if not bwData or type(bwData.namespaces) ~= "table" then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "BigWigs profile data is missing.")
        return false
    end

    local profileName = bwData.profile or PROFILE

    _G.BigWigs3DB = _G.BigWigs3DB or {}
    local db = _G.BigWigs3DB
    db.profileKeys = db.profileKeys or {}
    db.namespaces = db.namespaces or {}
    db.profiles = db.profiles or {}
    db.profiles[profileName] = db.profiles[profileName] or {}

    for nsName, nsData in pairs(bwData.namespaces) do
        db.namespaces[nsName] = db.namespaces[nsName] or {}
        if nsData.global then
            db.namespaces[nsName].global = DeepMerge(db.namespaces[nsName].global, nsData.global)
        end
        if nsData.profiles and nsData.profiles[profileName] then
            db.namespaces[nsName].profiles = db.namespaces[nsName].profiles or {}
            db.namespaces[nsName].profiles[profileName] = DeepMerge(
                db.namespaces[nsName].profiles[profileName],
                nsData.profiles[profileName]
            )
        end
    end

    local playerKey = GetPlayerProfileKey()
    if playerKey then
        db.profileKeys[playerKey] = profileName
    end

    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "BigWigs profile injected. Type /reload to apply.")
    return true
end

-----------------------------------------------------------
-- Northern Sky Raid Tools (silent import, overwrites existing + all characters)
-----------------------------------------------------------
function ott1:ImportNSRT()
    if not CanImport("Northern Sky Raid Tools", "NorthernSkyRaidTools") then
        return false
    end

    if not (_G.NSAPI and NSAPI.ImportProfileString) then
        print(ERR .. "This NSRT version has no ImportProfileString API. Update NSRT.")
        return false
    end

    local function ApplyToAllCharacters(profileName)
        if type(_G.NSRT) == "table" and type(_G.NSRT.ProfileKeys) == "table" then
            _G.NSRT.MainProfile = profileName
            for profileKey in pairs(_G.NSRT.ProfileKeys) do
                _G.NSRT.ProfileKeys[profileKey] = profileName
            end
        end
        if NSAPI.SetProfile then
            NSAPI:SetProfile(profileName)
        end
    end

    local importStr = self.Strings and self.Strings.NSRT
    if not importStr or importStr == "" then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "NSRT import string is missing.")
        return false
    end

    local exists = (NSAPI.ProfileExists and NSAPI:ProfileExists(PROFILE))
        or (type(_G.NSRT) == "table" and type(_G.NSRT.Profiles) == "table" and _G.NSRT.Profiles[PROFILE] ~= nil)

    local importedName, reason
    if exists then
        -- ImportProfileString never overwrites (it would create "ott1UI 2"),
        -- so replace the existing profile in place with OverrideProfile.
        if not NSAPI.OverrideProfile then
            DEFAULT_CHAT_FRAME:AddMessage(ERR .. "NSRT profile '" .. PROFILE .. "' exists and this NSRT version can't overwrite it. Update NSRT.")
            return false
        end
        importedName, reason = NSAPI:OverrideProfile(importStr, PROFILE, { allowSharedData = true })
    else
        importedName, reason = NSAPI:ImportProfileString(importStr, PROFILE, true, false)
    end

    if not importedName then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "NSRT import failed (" .. tostring(reason or "invalid string") .. ").")
        return false
    end

    ApplyToAllCharacters(importedName)

    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "NSRT profile '" .. tostring(importedName) .. "' imported and applied to all characters.")
    return true
end

-----------------------------------------------------------
-- Myslot (class-matched: Mage or Priest profile)
-----------------------------------------------------------
function ott1:GetMyslotClass()
    local _, class = UnitClass("player")
    local myslotStrings = self.Strings and self.Strings.Myslot
    return class, type(myslotStrings) == "table" and myslotStrings[class] ~= nil
end

StaticPopupDialogs["OTT1UI_MYSLOT_CONFIRM"] = {
    text = "ott1UI: Import the %s Myslot profile?\nThis overwrites your action bars, macros and keybinds.",
    button1 = YES,
    button2 = NO,
    OnAccept = function(_, name)
        if InCombatLockdown() then
            print(ERR .. "Can't import Myslot in combat.")
            return
        end
        if SlashCmdList and SlashCmdList.MYSLOT then
            SlashCmdList.MYSLOT("load " .. name)
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

function ott1:ImportMyslot()
    if not (self.IsOwner and self:IsOwner()) then
        return false
    end

    if not CanImport("Myslot", "Myslot") or not (SlashCmdList and SlashCmdList.MYSLOT) then
        return false
    end

    local class, hasProfile = self:GetMyslotClass()
    if not hasProfile then
        print(ERR .. "No Myslot profile for this class.")
        return false
    end

    MyslotExports = MyslotExports or {}
    MyslotExports.exports = MyslotExports.exports or {}
    local name = PROFILE .. "_" .. class
    local value = self.Strings.Myslot[class]
    local found
    for _, p in ipairs(MyslotExports.exports) do
        if p.name == name then
            p.value = value
            found = true
            break
        end
    end
    if not found then
        table.insert(MyslotExports.exports, { name = name, value = value })
    end

    StaticPopup_Show("OTT1UI_MYSLOT_CONFIRM", UnitClass("player"), nil, name)
    return true
end

-----------------------------------------------------------
-- Blizzard Edit Mode (creates or overwrites "ott1UI" & activates)
-----------------------------------------------------------
local function NormalizeEditModeLayoutType(rawType, fallbackType)
    local emType = Enum and Enum.EditModeLayoutType
    if emType then
        if rawType == emType.Account or rawType == emType.Character then
            return rawType
        end
        -- Export strings sometimes use 0 for Account
        if rawType == 0 and emType.Account then
            return emType.Account
        end
        if fallbackType == emType.Account or fallbackType == emType.Character then
            return fallbackType
        end
        return emType.Account or 1
    end
    return rawType or fallbackType or 1
end

function ott1:ImportEditMode()
    if not CanImport("Blizzard Edit Mode") then
        return false
    end

    if not (_G.C_EditMode and C_EditMode.ConvertStringToLayoutInfo and C_EditMode.GetLayouts and C_EditMode.SaveLayouts) then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Edit Mode APIs are unavailable on this client.")
        return false
    end

    local importStr = self.Strings and self.Strings.EditMode
    if not importStr or importStr == "" then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Edit Mode import string (Strings.EditMode) is missing.")
        return false
    end

    local decodeOk, layoutInfo = pcall(C_EditMode.ConvertStringToLayoutInfo, importStr)
    if not decodeOk or type(layoutInfo) ~= "table" or type(layoutInfo.systems) ~= "table" then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Failed to decode Edit Mode import string or systems table missing.")
        return false
    end

    local layoutData = C_EditMode.GetLayouts()
    if type(layoutData) ~= "table" or type(layoutData.layouts) ~= "table" then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Could not read current Edit Mode layouts.")
        return false
    end

    -- Check if "ott1UI" already exists in custom layouts
    local targetCustomIndex
    local existingLayout
    for idx, existing in ipairs(layoutData.layouts) do
        if existing and existing.layoutName == PROFILE then
            targetCustomIndex = idx
            existingLayout = existing
            break
        end
    end

    local validLayoutType = NormalizeEditModeLayoutType(
        layoutInfo.layoutType,
        existingLayout and existingLayout.layoutType
    )

    layoutInfo.layoutName = PROFILE
    layoutInfo.layoutType = validLayoutType

    if targetCustomIndex and type(existingLayout) == "table" then
        -- Overwrite existing "ott1UI" layout in place without creating a copy
        existingLayout.layoutName = PROFILE
        existingLayout.layoutType = validLayoutType
        existingLayout.systems = layoutInfo.systems
        for k, v in pairs(layoutInfo) do
            if k ~= "layoutName" and k ~= "layoutType" then
                existingLayout[k] = v
            end
        end
        layoutData.layouts[targetCustomIndex] = existingLayout
    else
        table.insert(layoutData.layouts, layoutInfo)
        targetCustomIndex = #layoutData.layouts
    end

    local presetCount = (Enum and Enum.EditModePresetLayoutsMeta and Enum.EditModePresetLayoutsMeta.NumValues) or 2
    local activeIndex = presetCount + targetCustomIndex
    layoutData.activeLayout = activeIndex

    local saveOk, saveErr = pcall(C_EditMode.SaveLayouts, layoutData)
    if not saveOk then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Failed to save Edit Mode layout: " .. tostring(saveErr))
        return false
    end

    -- Verify whether C_EditMode persisted "ott1UI"
    local afterSave = C_EditMode.GetLayouts()
    local persisted = false
    if afterSave and type(afterSave.layouts) == "table" then
        for _, l in ipairs(afterSave.layouts) do
            if l and l.layoutName == PROFILE then
                persisted = true
                break
            end
        end
    end

    if not persisted then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Edit Mode rejected saving layout '" .. PROFILE .. "' (check layoutType or export string).")
        return false
    end

    if C_EditMode.SetActiveLayout then
        if C_Timer and C_Timer.After then
            C_Timer.After(0, function()
                pcall(C_EditMode.SetActiveLayout, activeIndex)
            end)
        else
            pcall(C_EditMode.SetActiveLayout, activeIndex)
        end
    end

    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "Blizzard Edit Mode layout '" .. PROFILE .. "' saved and enabled.")
    return true
end

-----------------------------------------------------------
-- Blizzard Cooldown Manager (one layout per specialization)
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
local CDM_CLASS_NAMES = {
    DEATHKNIGHT = "DeathKnight", DEMONHUNTER = "DemonHunter", DRUID = "Druid",
    EVOKER = "Evoker", HUNTER = "Hunter", MAGE = "Mage", MONK = "Monk",
    PALADIN = "Paladin", PRIEST = "Priest", ROGUE = "Rogue", SHAMAN = "Shaman",
    WARLOCK = "Warlock", WARRIOR = "Warrior",
}
-- Blizzard encodes class/spec as classID * 10 + specialization index.
local CDM_CLASS_IDS = {
    WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5,
    DEATHKNIGHT = 6, SHAMAN = 7, MAGE = 8, WARLOCK = 9, MONK = 10,
    DRUID = 11, DEMONHUNTER = 12, EVOKER = 13,
}

function ott1:ImportCooldownManager(classToken)
    if not CanImport("Cooldown Manager") then return false end
    if not (_G.C_AddOns and C_AddOns.LoadAddOn) then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Cooldown Manager APIs are unavailable.")
        return false
    end
    if not C_AddOns.IsAddOnLoaded("Blizzard_CooldownViewer") then
        local loaded, reason = C_AddOns.LoadAddOn("Blizzard_CooldownViewer")
        if not loaded then
            DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Could not load Blizzard Cooldown Manager: " .. tostring(reason))
            return false
        end
    end

    local settings = _G.CooldownViewerSettings
    local manager = settings and settings.GetLayoutManager and settings:GetLayoutManager()
    if not (manager and manager.CreateLayoutsFromSerializedData and manager.ImportLayout and manager.RemoveLayout) then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Cooldown Manager layout APIs are unavailable.")
        return false
    end

    if not classToken then
        local _, playerClass = UnitClass("player")
        classToken = playerClass
    end
    local specsForClass = CDM_SPEC_NAMES[classToken]
    if not specsForClass then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Could not determine the class to import.")
        return false
    end

    local imported, failed = 0, {}
    for key, specName in pairs({ [classToken] = specsForClass }) do
        -- key is the class token; enumerate in-game specialization order.
        for specIndex, shortName in ipairs(specName) do
            local className = CDM_CLASS_NAMES[key]
            local stringKey = className .. shortName
            local raw = self.Strings and self.Strings[stringKey]
            local layoutName = "ott1UI " .. shortName
            local ids
            if type(raw) == "string" and raw ~= "" then
                local ok, result = pcall(manager.CreateLayoutsFromSerializedData, manager, raw)
                if ok then ids = result end
            end
            local layout = ids and ids[1] and manager:GetLayout(ids[1])
            if layout then
                -- Remove any pre-existing copy and the temporary decoded layout,
                -- then add a copy under our stable name while preserving its spec tag.
                local tag = CDM_CLASS_IDS[key] * 10 + specIndex
                local copy = manager:CopyLayout(layout)
                copy.classAndSpecTag = tag
                for id, existing in manager:EnumerateLayouts() do
                    if id ~= ids[1] and existing and existing.layoutName == layoutName
                        and existing.classAndSpecTag == tag then
                        manager:RemoveLayout(id)
                    end
                end
                manager:RemoveLayout(ids[1])
                if CooldownManagerLayout_SetName then CooldownManagerLayout_SetName(copy, layoutName) else copy.layoutName = layoutName end
                local addOk, added = pcall(manager.ImportLayout, manager, layoutName, copy)
                if addOk and added then
                    manager:SetPreviouslyActiveLayout(added)
                    imported = imported + 1
                else
                    failed[#failed + 1] = stringKey
                end
            else
                failed[#failed + 1] = stringKey
            end
        end
    end

    if imported == 0 then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "No Cooldown Manager layouts were imported.")
        return false
    end
    local _, playerClass = UnitClass("player")
    local playerSpecIndex = GetSpecialization and GetSpecialization()
    local playerSpecName = playerClass and CDM_SPEC_NAMES[playerClass] and playerSpecIndex
        and CDM_SPEC_NAMES[playerClass][playerSpecIndex]
    if playerSpecName then
        local currentTag = CDM_CLASS_IDS[playerClass] * 10 + playerSpecIndex
        local currentLayout = manager:GetLayoutByName("ott1UI " .. playerSpecName, currentTag)
        if currentLayout then
            pcall(manager.SetActiveLayout, manager, currentLayout)
        end
    end
    if manager.SaveLayouts then
        pcall(manager.SaveLayouts, manager)
    end
    if #failed > 0 or imported ~= #specsForClass then
        DEFAULT_CHAT_FRAME:AddMessage(ERR .. "Only " .. imported .. " of " .. #specsForClass
            .. " Cooldown Manager layouts imported for " .. classToken .. ".")
        return false
    end
    if type(_G.ott1UIDB) == "table" and type(_G.ott1UIDB.cdmDeclined) == "table" then
        _G.ott1UIDB.cdmDeclined[classToken] = nil
    end
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. imported .. " Cooldown Manager layouts imported; current specialization applied."
        .. (#failed > 0 and (" Missing/failed: " .. table.concat(failed, ", ")) or ""))
    return true
end

-----------------------------------------------------------
-- Everything, in order: BigWigs -> NSRT -> Myslot -> EditMode -> CDM -> Baganator -> EUI
-----------------------------------------------------------
function ott1:ImportAll()
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. "Starting full profile import...")

    local allOk = true
    local function Run(method)
        if self[method] and self[method](self) == false then
            allOk = false
        end
    end

    Run("ImportBigWigs")
    Run("ImportNSRT")
    if self:IsOwner() then
        Run("ImportMyslot")
    end
    Run("ImportEditMode")
    Run("ImportCooldownManager")
    Run("ImportBaganator")
    Run("ImportEUI")

    return allOk
end
