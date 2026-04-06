local addonName, addon = ...
addon.showRatings = false
addon.filterPatterns = {}

-- Triple confirmation popups for showing ratings
StaticPopupDialogs["GLADPUSH_CONFIRM_1"] = {
    text = "Are you sure you want to show ratings?",
    button1 = "Yes",
    button2 = "No",
    OnAccept = function()
        StaticPopup_Show("GLADPUSH_CONFIRM_2")
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

StaticPopupDialogs["GLADPUSH_CONFIRM_2"] = {
    text = "Are you REALLY sure? Seeing ratings may cause tilt!",
    button1 = "Yes, I'm sure",
    button2 = "No, protect me",
    OnAccept = function()
        StaticPopup_Show("GLADPUSH_CONFIRM_3")
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

StaticPopupDialogs["GLADPUSH_CONFIRM_3"] = {
    text = "FINAL WARNING: This will reveal ALL hidden ratings. Proceed?",
    button1 = "Show Ratings",
    button2 = "Keep me safe",
    OnAccept = function()
        addon.showRatings = true
        if ShowRatingsButton then
            ShowRatingsButton:SetText("Hide Ratings")
        end
        ConquestFrame_Update(ConquestFrame)
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

local function CreateToggleButton()
    local button = CreateFrame("Button", "ShowRatingsButton", PVPQueueFrame, "UIPanelButtonTemplate")
    button:SetSize(120, 22)
    button:SetPoint("BOTTOMLEFT", PVPQueueFrame, "BOTTOMLEFT", 10, 10)
    button:SetText("Show Ratings")
    button:SetFrameStrata("HIGH")
    button:SetScript("OnClick", function()
        if addon.showRatings then
            addon.showRatings = false
            button:SetText("Show Ratings")
            ConquestFrame_Update(ConquestFrame)
        else
            StaticPopup_Show("GLADPUSH_CONFIRM_1")
        end
    end)
end

local function GetCurrentRating(ratingType)
    local rating = 0
    if ratingType == "ARENA_2v2" then
        rating = GetPersonalRatedInfo(1)
    elseif ratingType == "ARENA_3v3" then
        rating = GetPersonalRatedInfo(2)
    elseif ratingType == "RatedBG" then
        rating = GetPersonalRatedInfo(4)
    elseif ratingType == "RatedSoloShuffle" then
        rating = C_PvP.GetRatingInfo(11).personalRating
    elseif ratingType == "RatedBGBlitz" then
        rating = C_PvP.GetRatingInfo(12).personalRating
    end
    return rating
end

local function UpdateRatingDisplay(frame, ratingType)
    if addon.showRatings then
        local rating = GetCurrentRating(ratingType)
        frame.CurrentRating:SetText(rating)
        frame.Tier:Show()
    else
        frame.CurrentRating:SetText("|cFF00FF00GladPush")
        frame.Tier:Hide()
    end
end

local function updateMe(self)
    local brackets = {
        {"Arena2v2", "ARENA_2v2"},
        {"Arena3v3", "ARENA_3v3"},
        {"RatedBG", "RatedBG"},
        {"RatedSoloShuffle", "RatedSoloShuffle"},
        {"RatedBGBlitz", "RatedBGBlitz"},
    }
    for _, info in ipairs(brackets) do
        local frame = self[info[1]]
        if frame and frame.CurrentRating and frame.Tier then
            pcall(UpdateRatingDisplay, frame, info[2])
        end
    end
end

local function hideInspectedRating(self)
    for _, pvpType in ipairs({"Arena2v2", "Arena3v3", "RatedBG", "RatedSoloShuffle", "RatedBGBlitz"}) do
        local frame = InspectPVPFrame[pvpType]
        if frame then
            frame.Rating:SetText(addon.showRatings and frame.Rating.regularText or "?")
            frame.Record:SetText(addon.showRatings and frame.Record.regularText or "? - ?")
        end
    end
end

local function hideTooltip(self)
    if not addon.showRatings then
        GameTooltip:Hide()
        ConquestTooltip:Hide()
    end
end

local function hideTier()
    if not addon.showRatings then
        PVPQueueFrame.HonorInset.RatedPanel.Tier:Hide()
    end
end

-- Stop all animation groups on a frame and its children so the engine
-- can't overwrite alpha after our Lua scripts run.
local function StopAllAnimations(frame)
    if not frame then return end
    if frame.GetAnimationGroups then
        for _, ag in ipairs({frame:GetAnimationGroups()}) do
            ag:Stop()
        end
    end
    if frame.GetChildren then
        for _, child in ipairs({frame:GetChildren()}) do
            StopAllAnimations(child)
        end
    end
end

-- Hide rating containers on the results screen. Stopping the animations
-- prevents the engine-level alpha updates that cause shimmer, and Hide()
-- ensures the frame never renders even if something else touches alpha.
local function hideMatchResultsRating()
    if addon.showRatings then return end
    if not PVPMatchResults or not PVPMatchResults.content then return end

    for _, key in ipairs({"tabContainer", "earningsContainer"}) do
        local container = PVPMatchResults.content[key]
        if container then
            StopAllAnimations(container)
            container:SetAlpha(0)
            container:EnableMouse(false)
            container:Hide()
            -- Hook Show so Blizzard can't re-show the container
            if not container._tiltShieldHooked then
                hooksecurefunc(container, "Show", function(self)
                    if not addon.showRatings then
                        StopAllAnimations(self)
                        self:SetAlpha(0)
                        self:Hide()
                    end
                end)
                container._tiltShieldHooked = true
            end
        end
    end
end

local pvpHooked = false
local inspectHooked = false
local matchHooked = false

local function SetupPVPHooks()
    if pvpHooked then return end
    if not PVPQueueFrame then return end

    CreateToggleButton()
    if ConquestFrame_Update then
        hooksecurefunc("ConquestFrame_Update", updateMe)
    end
    if PVPQueueFrame.HonorInset and PVPQueueFrame.HonorInset.RatedPanel then
        hooksecurefunc(PVPQueueFrame.HonorInset.RatedPanel, "Show", hideTier)
    end
    if ConquestFrame then
        for _, pvpType in ipairs({"Arena2v2", "Arena3v3", "RatedBG", "RatedSoloShuffle", "RatedBGBlitz"}) do
            local frame = ConquestFrame[pvpType]
            if frame then
                frame:HookScript("OnEnter", hideTooltip)
                frame:HookScript("OnLeave", hideTooltip)
            end
        end
    end

    pvpHooked = true
end

local function SetupInspectHooks()
    if inspectHooked then return end
    if not InspectPVPFrame_Update then return end
    hooksecurefunc("InspectPVPFrame_Update", hideInspectedRating)
    inspectHooked = true
end

local function SetupMatchHooks()
    if matchHooked then return end
    if not PVPMatchResults then return end
    PVPMatchResults:HookScript("OnUpdate", hideMatchResultsRating)
    matchHooked = true
end

-- Initialize saved variables on our own ADDON_LOADED only
local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("ADDON_LOADED")
initFrame:SetScript("OnEvent", function(self, event, arg1)
    if arg1 == addonName then
        GladPushDB = GladPushDB or {}
        if not GladPushDB.filterPatterns then
            GladPushDB.filterPatterns = {}
            for _, p in ipairs(addon.defaultFilterPatterns or {}) do
                GladPushDB.filterPatterns[#GladPushDB.filterPatterns + 1] = p
            end
        end
        addon.filterPatterns = GladPushDB.filterPatterns
        self:UnregisterEvent("ADDON_LOADED")
    end
end)

-- Poll for Blizzard addon availability instead of using ADDON_LOADED.
-- This avoids running insecure code during Blizzard's secure on-demand
-- loading path, which would taint the PVP UI and grey out the Rated tab.
local poller = CreateFrame("Frame")
poller:SetScript("OnUpdate", function(self)
    if not pvpHooked and PVPQueueFrame then
        SetupPVPHooks()
    end
    if not inspectHooked and InspectPVPFrame_Update then
        SetupInspectHooks()
    end
    if not matchHooked and PVPMatchResults then
        SetupMatchHooks()
    end
    if pvpHooked and inspectHooked and matchHooked then
        self:SetScript("OnUpdate", nil)
    end
end)
