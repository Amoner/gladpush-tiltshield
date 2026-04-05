local addonName, addon = ...

-- Safely check if we're in a rated PvP match
local function IsInRatedPvP()
    local checks = {
        "IsRatedBattleground", "IsRatedArena", "IsRatedSoloShuffle",
        "IsSoloShuffle", "IsRatedSoloRBG",
    }
    for _, funcName in ipairs(checks) do
        if C_PvP[funcName] and C_PvP[funcName]() then
            return true
        end
    end
    return false
end

-- Check if a column is rating-related by inspecting its properties
local function IsRatingColumn(col)
    for key, value in pairs(col) do
        if key ~= "tableBuilder" then
            if type(value) == "string" then
                local lower = value:lower()
                if lower:find("rating") or lower:find("matchmak") then
                    return true
                end
            elseif type(value) == "table" then
                for _, v in pairs(value) do
                    if type(v) == "string" then
                        local lower = v:lower()
                        if lower:find("rating") or lower:find("matchmak") then
                            return true
                        end
                    end
                end
            end
        end
    end
    return false
end

-- Remove rating columns from the table builder
local function removeRatingColumns(tableBuilder)
    if addon.showRatings then return end
    if not IsInRatedPvP() then return end
    if not tableBuilder or not tableBuilder.columns then return end

    -- Try to identify and remove rating columns by their properties
    local removedAny = false
    for i = #tableBuilder.columns, 1, -1 do
        if IsRatingColumn(tableBuilder.columns[i]) then
            tremove(tableBuilder.columns, i)
            removedAny = true
        end
    end

    -- Fallback: remove last 2 columns if detection didn't find anything
    if not removedAny then
        tremove(tableBuilder.columns)
        tremove(tableBuilder.columns)
    end
end

-- Register the hook when ConstructPVPMatchTable becomes available
local hooked = false
local function SetupMatchHooks()
    if hooked then return end
    if type(ConstructPVPMatchTable) == "function" then
        hooksecurefunc("ConstructPVPMatchTable", removeRatingColumns)
        hooked = true
    end
end

-- Try to hook immediately (works if Blizzard_PVPMatch was force-loaded via RequiredDeps)
SetupMatchHooks()

-- Fallback: wait for Blizzard_PVPMatch to load on demand
if not hooked then
    local f = CreateFrame("Frame")
    f:RegisterEvent("ADDON_LOADED")
    f:SetScript("OnEvent", function(self, event, loadedAddon)
        if loadedAddon == "Blizzard_PVPMatch" then
            SetupMatchHooks()
            self:UnregisterEvent("ADDON_LOADED")
        end
    end)
end
