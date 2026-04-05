local addonName, addon = ...

-- Default filter patterns (Lua pattern syntax, matched case-insensitive)
addon.defaultFilterPatterns = {
    "wtf",
    "wth",
    "ffs",
    "omfg",
    "shit",
    "dumbass",
    "horrible",
    "awful",
    "piss%w* off",
    "piece of shit",
    "piece of crap",
    "piece of junk",
    "what the fuck",
    "what the hell",
    "fuck%w* broken",
    "fuck%w* useless",
    "fuck%w* terrible",
    "fuck%w* awful",
    "fuck%w* horrible",
    "fuck you",
    "screw this",
    "screw you",
    "so frustrating",
    "this sucks",
    "damn it",
}

local encouragements = {
    "Focus on your own play, you're doing great.",
    "You played that well. Keep it up!",
    "You can't control others' actions, only your own.",
    "Stay focused on what YOU can do.",
    "You're improving with every game.",
    "Don't worry about the outcome, just play YOUR game.",
    "Take a deep breath. You've got this.",
    "Focus on the next play, not the last one.",
    "You did great. Keep that energy going!",
    "One game at a time. Stay in the moment.",
    "Trust your instincts, they're better than you think.",
    "Win or lose, you're getting better every match.",
    "Control what you can, let go of what you can't.",
    "Your effort is what matters. Keep going!",
    "Stay calm and trust your gameplay.",
    "Every great player has tough games. Keep pushing!",
    "You're stronger than one bad moment.",
    "Focus forward. The next play is what counts.",
    "Your growth matters more than any single game.",
    "Block out the noise. Play YOUR game.",
}

-- Check if a message matches any filter pattern (case-insensitive)
local function MatchesFilter(msg)
    if not addon.filterPatterns then return false end
    local lowerMsg = msg:lower()
    for _, pattern in ipairs(addon.filterPatterns) do
        local ok, matched = pcall(string.find, lowerMsg, pattern:lower())
        if ok and matched then
            return true
        end
    end
    return false
end

-- Filter for whispers: block pattern matches, replace with encouragement in arena
local function whisperFilter(self, event, msg, sender, ...)
    -- Pattern filter (always active)
    if MatchesFilter(msg) then
        return true
    end

    -- Replace with encouragement during arena
    local _, instanceType = IsInInstance()
    if instanceType == "arena" and not addon.showRatings then
        local newMsg = encouragements[math.random(#encouragements)]
        return false, newMsg, sender, ...
    end
end

-- Filter for party/say: block pattern matches
local function chatFilter(self, event, msg, sender, ...)
    if MatchesFilter(msg) then
        return true
    end
end

ChatFrame_AddMessageEventFilter("CHAT_MSG_WHISPER", whisperFilter)
ChatFrame_AddMessageEventFilter("CHAT_MSG_PARTY", chatFilter)
ChatFrame_AddMessageEventFilter("CHAT_MSG_PARTY_LEADER", chatFilter)
ChatFrame_AddMessageEventFilter("CHAT_MSG_SAY", chatFilter)

-- Slash commands for managing filter patterns
SLASH_GLADPUSH1 = "/gladpush"
SLASH_GLADPUSH2 = "/gp"
SlashCmdList["GLADPUSH"] = function(input)
    local cmd, arg = input:match("^(%S+)%s*(.*)")
    cmd = cmd and cmd:lower() or ""

    if cmd == "add" and arg ~= "" then
        local ok = pcall(string.find, "", arg)
        if ok then
            table.insert(addon.filterPatterns, arg)
            GladPushDB.filterPatterns = addon.filterPatterns
            print("|cFF00FF00GladPush:|r Added filter: " .. arg)
        else
            print("|cFFFF0000GladPush:|r Invalid pattern: " .. arg)
        end
    elseif cmd == "remove" and arg ~= "" then
        for i, pattern in ipairs(addon.filterPatterns) do
            if pattern == arg then
                table.remove(addon.filterPatterns, i)
                GladPushDB.filterPatterns = addon.filterPatterns
                print("|cFF00FF00GladPush:|r Removed filter: " .. arg)
                return
            end
        end
        print("|cFFFF0000GladPush:|r Pattern not found: " .. arg)
    elseif cmd == "list" then
        if #addon.filterPatterns == 0 then
            print("|cFF00FF00GladPush:|r No filter patterns set.")
        else
            print("|cFF00FF00GladPush:|r Filter patterns:")
            for i, pattern in ipairs(addon.filterPatterns) do
                print("  " .. i .. ". " .. pattern)
            end
        end
    elseif cmd == "clear" then
        wipe(addon.filterPatterns)
        GladPushDB.filterPatterns = addon.filterPatterns
        print("|cFF00FF00GladPush:|r All filter patterns cleared.")
    elseif cmd == "reset" then
        wipe(addon.filterPatterns)
        for _, p in ipairs(addon.defaultFilterPatterns) do
            addon.filterPatterns[#addon.filterPatterns + 1] = p
        end
        GladPushDB.filterPatterns = addon.filterPatterns
        print("|cFF00FF00GladPush:|r Filter patterns reset to defaults (" .. #addon.filterPatterns .. " patterns).")
    else
        print("|cFF00FF00GladPush TiltShield|r v2.0 — gladpush.gg")
        print("  /gp add <pattern> - Add a chat filter pattern")
        print("  /gp remove <pattern> - Remove a filter pattern")
        print("  /gp list - List all filter patterns")
        print("  /gp clear - Clear all filter patterns")
        print("  /gp reset - Reset to default filter patterns")
        print("  Patterns use Lua pattern syntax (case-insensitive)")
        print("  Example: /gp add trash")
        print("  Example: /gp add %d%d%d%d (blocks 4-digit numbers like ratings)")
    end
end
