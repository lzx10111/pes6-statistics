local Console = _G.Classes.Console
local ConsoleDocs = _G.Classes.ConsoleDocs
local ConsoleUtils = _G.Classes.ConsoleUtils

local ConsoleCommands = {}

local INTERNAL_METHODS = {
    execute = true,
    getCommandList = true
}

-- ==========================================
-- NAVEGACIÓN Y DATOS DEL JUEGO
-- ==========================================

function ConsoleCommands.pwd()
    Console.system("Current path: " .. ConsoleUtils.getPathString(), "pwd")
end

function ConsoleCommands.ls()
    local node = ConsoleUtils.resolveNode()
    if type(node) ~= "table" then
        Console.system("Current node is a value: " .. tostring(node), "ls")
        return
    end

    ConsoleUtils.lastLsKeys = {}
    for k, _ in pairs(node) do
        table.insert(ConsoleUtils.lastLsKeys, k)
    end
    table.sort(ConsoleUtils.lastLsKeys, function(a, b) return tostring(a) < tostring(b) end)

    Console.system("Contents of " .. ConsoleUtils.getPathString() .. ":", "ls")
    for idx, k in ipairs(ConsoleUtils.lastLsKeys) do
        local v = node[k]
        local suffix = (type(v) == "table") and "/" or (" = " .. tostring(v))
        Console.system(string.format("  [%d] %s%s", idx, tostring(k), suffix))
    end
end

function ConsoleCommands.cd(ctx, target)
    if not target or target == "" or target == "/" or target == "root" then
        ConsoleUtils.currentPath = {}
        Console.system("Moved to: " .. ConsoleUtils.getPathString(), "cd")
        ConsoleCommands.ls()
        return
    end

    if target == ".." then
        if #ConsoleUtils.currentPath > 0 then table.remove(ConsoleUtils.currentPath) end
        Console.system("Moved to: " .. ConsoleUtils.getPathString(), "cd")
        ConsoleCommands.ls()
        return
    end

    local currentNode = ConsoleUtils.resolveNode()
    if type(currentNode) ~= "table" then
        Console.error("Current path is not a table.")
        return
    end

    local matchedKey, multipleMatches = ConsoleUtils.matchTableKey(currentNode, target, ConsoleUtils.lastLsKeys)

    if multipleMatches then
        Console.system("Multiple matches: " .. table.concat(multipleMatches, ", "), "cd")
        return
    elseif matchedKey == nil then
        Console.error("Path not found: " .. ConsoleUtils.getPathString() .. "." .. target)
        return
    end

    table.insert(ConsoleUtils.currentPath, matchedKey)
    Console.system("Moved to: " .. ConsoleUtils.getPathString(), "cd")
    ConsoleCommands.ls()
end

function ConsoleCommands.view(ctx, extraPath)
    local fullLabel = ConsoleUtils.getPathString() .. ((extraPath and extraPath ~= "") and ("." .. extraPath) or "")
    Console.system("Viewing: " .. fullLabel, "view")

    ---@diagnostic disable-next-line: undefined-global
    createThread(function(thread)
        local targetNode = ConsoleUtils.resolveNode(extraPath)
        thread.synchronize(function()
            if targetNode ~= nil then
                ctx.formEvents.viewData(fullLabel, targetNode)
            else
                Console.error("Path not found: " .. fullLabel)
            end
        end)
    end)
end

function ConsoleCommands.view_game_data(ctx, extraPath)
    ConsoleCommands.view(ctx, extraPath)
end

function ConsoleCommands.save(ctx, extraPath)
    local fullLabel = ConsoleUtils.getPathString() .. ((extraPath and extraPath ~= "") and ("." .. extraPath) or "")

    if #ConsoleUtils.currentPath == 0 and (not extraPath or extraPath == "") then
        Console.system("Force saves full game data.", "save")
        ctx.formManager.tmrDataSaver.Enabled = true
        return
    end

    Console.system("Saving partial data: " .. fullLabel, "save")

    ---@diagnostic disable-next-line: undefined-global
    createThread(function(thread)
        local targetNode = ConsoleUtils.resolveNode(extraPath)
        if targetNode == nil then
            thread.synchronize(function() Console.error("Path not found: " .. fullLabel) end)
            return
        end

        local connector = _G.Classes.ConnectorCentral
        local success, err = pcall(function()
            connector:send("MATCH_DATA_PART", { path = fullLabel, data = targetNode })
        end)

        thread.synchronize(function()
            if success then
                Console.data("Saved successfully: " .. fullLabel)
            else
                Console.error("Failed to save " .. fullLabel .. ": " .. tostring(err))
            end
        end)
    end)
end

function ConsoleCommands.save_game_data(ctx)
    Console.system("Force saves game data.", "save_game_data")
    ctx.formManager.tmrDataSaver.Enabled = true
end

-- ==========================================
-- SISTEMA, DIAGNÓSTICO Y PRODUCCIÓN (.EXE)
-- ==========================================

function ConsoleCommands.status()
    local ceVer = (getCEVersion and getCEVersion()) or "Compiled EXE"
    local pid = (getOpenedProcessID and getOpenedProcessID()) or 0
    local procStatus = (pid > 0) and ("Attached (PID: " .. pid .. ")") or "NOT ATTACHED"
    local memKB = math.floor(collectgarbage("count"))
    
    local classCount = 0
    for _ in pairs(_G.Classes or {}) do classCount = classCount + 1 end

    Console.system("=== SYSTEM STATUS ===", "status")
    Console.system(string.format("  Engine: %s | Process: %s", tostring(ceVer), procStatus))
    Console.system(string.format("  Loaded Classes: %d | Lua Memory: %d KB", classCount, memKB))
end

function ConsoleCommands.export_log(ctx, arg)
    local filename = (arg and arg ~= "") and arg or os.date("pes6_console_%Y%m%d_%H%M%S.log")
    local file, err = io.open(filename, "w")
    
    if not file then
        Console.error("Could not create log file: " .. tostring(err))
        return
    end

    local history = Console.getHistory()
    for _, line in ipairs(history) do
        file:write(line .. "\n")
    end
    file:close()
    
    Console.data("Console log exported to: " .. filename .. " (" .. #history .. " lines)")
end

function ConsoleCommands.boot_logs()
    local logs = _G.BootLogs or {}
    local errs = _G.BootErrors or {}
    
    Console.system(string.format("Boot Logs: %d | Boot Errors: %d", #logs, #errs), "boot_logs")
    for _, msg in ipairs(logs) do Console.log(msg) end
    for _, err in ipairs(errs) do Console.error(err) end
end

function ConsoleCommands.eval(ctx, arg)
    if not arg or arg == "" then
        Console.error("Usage: /eval <lua code>")
        return
    end

    local fn, compileErr = loadstring(arg)
    if not fn then
        Console.error("Syntax error: " .. tostring(compileErr))
        return
    end

    local ok, result = pcall(fn)
    if ok then
        if result ~= nil then
            Console.data("=> " .. tostring(result))
        else
            Console.system("Executed successfully (nil return).", "eval")
        end
    else
        Console.error("Runtime error: " .. tostring(result))
    end
end

function ConsoleCommands.view_classnames(ctx)
    Console.system("View classnames.", "view_classnames")
    local classNames = {}
    for className, _ in pairs(_G.Classes) do
        table.insert(classNames, className)
    end
    table.sort(classNames)
    ctx.formEvents.viewData("view_classnames", classNames)
end

function ConsoleCommands.clear()
    Console.clear()
end

function ConsoleCommands.help(ctx, target)
    local validCommands = ConsoleCommands.getCommandList()

    if not target or target == "" then
        ConsoleUtils.lastHelpCommands = validCommands
        Console.system("Available commands (use /help <index | prefix> for details):", "help")
        for idx, cmdName in ipairs(validCommands) do
            Console.system(string.format("  [%d] /%s", idx, cmdName))
        end
        return
    end

    if string.sub(target, 1, 1) == "/" then
        target = string.sub(target, 2)
    end

    local matchedCmd, multipleMatches = ConsoleUtils.matchCommandName(target, validCommands)

    if multipleMatches then
        Console.system("Multiple commands match '" .. target .. "': /" .. table.concat(multipleMatches, ", /"), "help")
        return
    elseif not matchedCmd then
        Console.error("Unknown command in help: " .. target)
        return
    end

    local doc = ConsoleDocs and ConsoleDocs.get(matchedCmd)
    if doc then
        Console.system(doc.usage .. " -> " .. doc.desc, matchedCmd)
    else
        Console.system("Command /" .. matchedCmd .. " has no detailed description yet.", matchedCmd)
    end
end

-- ==========================================
-- MÉTODOS INTERNOS DEL DESPACHADOR
-- ==========================================

function ConsoleCommands.getCommandList()
    local commands = {}
    for cmdName, handler in pairs(ConsoleCommands) do
        if type(handler) == "function" and not INTERNAL_METHODS[cmdName] then
            table.insert(commands, cmdName)
        end
    end
    table.sort(commands)
    return commands
end

function ConsoleCommands.execute(rawInput, formManager, formEvents)
    if not rawInput or rawInput == "" then return end

    local cmdName, arg = rawInput:match("^(%S+)%s*(.*)$")
    if not cmdName then return end

    if string.sub(cmdName, 1, 1) == "/" then
        cmdName = string.sub(cmdName, 2)
    end

    local handler = ConsoleCommands[cmdName]
    if type(handler) == "function" and not INTERNAL_METHODS[cmdName] then
        local ctx = { formManager = formManager, formEvents = formEvents }
        handler(ctx, arg)
    else
        Console.system("Invalid command: " .. cmdName .. " (type /help to see available commands)")
    end
end

return ConsoleCommands