local GameData = _G.Classes.GameData
local MatchStateReader = _G.Classes.MatchStateReader

local ConsoleUtils = {
    currentPath = {},
    lastLsKeys = {},
    lastHelpCommands = {}
}

function ConsoleUtils.getPathString()
    return (#ConsoleUtils.currentPath == 0)
        and "root"
        or ("root." .. table.concat(ConsoleUtils.currentPath, "."))
end

function ConsoleUtils.resolveNode(extraPath)
    GameData:updateData()
    local data = GameData:toTable()
    data.matchInterval = MatchStateReader.matchInterval

    local node = data
    for _, key in ipairs(ConsoleUtils.currentPath) do
        if type(node) == "table" then
            node = node[key] or node[tonumber(key)]
        else
            return nil
        end
    end

    if extraPath and extraPath ~= "" then
        for key in string.gmatch(extraPath, "[^%.]+") do
            if type(node) == "table" then
                node = node[key] or node[tonumber(key)]
            else
                return nil
            end
        end
    end

    return node
end

function ConsoleUtils.matchTableKey(tbl, target, indexedCache)
    local numTarget = tonumber(target)
    if numTarget and indexedCache and indexedCache[numTarget] ~= nil then
        return indexedCache[numTarget], nil
    end

    if tbl[target] ~= nil then
        return target, nil
    end

    local lowerTarget = string.lower(target)
    local matches = {}
    for k, _ in pairs(tbl) do
        local keyStr = tostring(k)
        if string.sub(string.lower(keyStr), 1, #lowerTarget) == lowerTarget then
            table.insert(matches, keyStr)
        end
    end

    table.sort(matches)
    if #matches == 1 then
        return matches[1], nil
    elseif #matches > 1 then
        return nil, matches
    end

    return nil, nil
end

function ConsoleUtils.matchCommandName(target, validCommands)
    local numTarget = tonumber(target)
    if numTarget and ConsoleUtils.lastHelpCommands[numTarget] then
        return ConsoleUtils.lastHelpCommands[numTarget], nil
    end

    for _, cmd in ipairs(validCommands) do
        if cmd == target then return cmd, nil end
    end

    local lowerTarget = string.lower(target)
    local matches = {}
    for _, cmdName in ipairs(validCommands) do
        if string.sub(string.lower(cmdName), 1, #lowerTarget) == lowerTarget then
            table.insert(matches, cmdName)
        end
    end

    if #matches == 1 then
        return matches[1], nil
    elseif #matches > 1 then
        return nil, matches
    end

    return nil, nil
end

return ConsoleUtils