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
    if not tableBuilder or not tableBuilder.columns then return end

    for i = #tableBuilder.columns, 1, -1 do
        if IsRatingColumn(tableBuilder.columns[i]) then
            tremove(tableBuilder.columns, i)
        end
    end
end

-- Register the hook when ConstructPVPMatchTable becomes available
local hooked = false
local function SetupMatchHooks()
    if hooked then return true end
    if type(ConstructPVPMatchTable) == "function" then
        hooksecurefunc("ConstructPVPMatchTable", removeRatingColumns)
        hooked = true
        return true
    end
end

-- Poll for ConstructPVPMatchTable instead of using ADDON_LOADED,
-- to avoid tainting Blizzard's secure on-demand loading path.
local poller = CreateFrame("Frame")
poller:SetScript("OnUpdate", function(self)
    if SetupMatchHooks() then
        self:SetScript("OnUpdate", nil)
    end
end)
