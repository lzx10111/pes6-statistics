_G.Classes = nil
collectgarbage("collect")

_G.Classes = {}
_G.BootLogs = {}
_G.BootErrors = {}
_G.IsFormReady = false

local mainForm = getMainForm()
if mainForm then
    mainForm.hide()
end

if CETrainer then
    CETrainer.hide()
end

local oldError = error

local function readTableFileText(tFile)
    local stream = tFile.getData()
    stream.Position = 0
    local bytes = stream.Read(stream.Size)
    return byteTableToString(bytes)
end

_G.print = function(...)
    local args = {...}
    for i = 1, #args do args[i] = tostring(args[i]) end
    local msg = table.concat(args, "\t")

    if _G.IsFormReady and _G.Classes.Console and _G.Classes.Console.lstConsole then
        _G.Classes.Console.log(msg)
    else
        table.insert(_G.BootLogs, msg)
    end
end

_G.error = function(msg, level)
    local errStr = tostring(msg)
    table.insert(_G.BootErrors, errStr)

    if _G.IsFormReady and _G.Classes.Console and _G.Classes.Console.lstConsole then
        _G.Classes.Console.error(errStr)
    else
        showMessage("Critical startup error:\n\n" .. errStr)
    end

    oldError(msg, level)
end

table.insert(package.loaders or package.searchers, function(moduleName)
    local filename = moduleName:gsub("%.", "/") .. ".lua"
    local tFile = findTableFile(filename)
    if tFile then
        local code = readTableFileText(tFile)
        local fn, err = loadstring(code, filename)
        if fn then
            return fn
        else
            error("Error compiling embedded module " .. filename .. ": " .. tostring(err))
        end
    end
    return "\n\tno embedded table file '" .. filename .. "'"
end)

local function loadEmbeddedClass(className)
    if _G.Classes[className] then return _G.Classes[className] end

    local filename = className .. ".lua"
    local tFile = findTableFile(filename)

    if not tFile then
        error("Embedded Table File not found: " .. filename)
    end

    local codeString = readTableFileText(tFile)

    if not codeString or codeString == "" then
        error("Embedded file is empty: " .. filename)
    end

    local luaFunction, compileErr = loadstring(codeString, filename)
    if not luaFunction then
        error("Syntax error in " .. filename .. ":\n" .. tostring(compileErr))
    end

    local returnedClass = luaFunction()
    if not returnedClass then
        error("Class " .. className .. " did not return a valid object.")
    end

    _G.Classes[className] = returnedClass
    return returnedClass
end

local LOAD_ORDER = {
    "Json",
    "ConnectorCentral",
    "Console",
    "ConsoleDocs",
    "Root",
    "String",
    "Bit",
    "ByteDecoder",
    "GameSession",
    "Data",
    "Address",
    "Math",
    "MatchSummaryTeamStats",
    "MatchSummaryStats",
    "Antecedent",
    "TeamGoalscorerItem",
    "TeamGoalscorerList",
    "Goalscorers",
    "TeamPossessionHistory",
    "PossessionHistoryArea",
    "PossessionHistory",
    "TeamShotsOnGoal",
    "ShotsOnGoal",
    "TeamSubstitutionsList",
    "Substitutions",
    "MatchIntervalHeatmaps",
    "MatchTacticalHeatmaps",
    "MatchHeatmaps",
    "MatchCornerKick",
    "MatchDribbling",
    "MatchFoulKicks",
    "MatchFouls",
    "MatchPass",
    "MatchPassesCut",
    "MatchPossessionZone",
    "MatchScoreBoard",
    "MatchShotsOnGoal",
    "MatchStats",
    "MatchResultsHome",
    "MatchResultsAway",
    "TeamCardListItem",
    "TeamCardList",
    "CardRegistration",
    "MatchDetails",
    "MatchPlayerPerformance",
    "MatchPlayerHeatmap",
    "MatchPlayerCornerKick",
    "MatchPlayerDribbling",
    "MatchPlayerFoulKicks",
    "MatchPlayerFouls",
    "MatchPlayerPass",
    "MatchPlayerPassesCut",
    "MatchPlayerPossessionZone",
    "MatchPlayerScoreBoard",
    "MatchPlayerShotsOnGoal",
    "MatchPlayerGoalkeeper",
    "PlayerMatchStats",
    "TeamIndividualMatchDataList",
    "IndividualMatchData",
    "MatchTeams",
    "MatchPlayers",
    "GameData",
    "MatchStateReader",
    "ConsoleUtils",
    "ConsoleCommands",
    "FormCreator",
    "FormCreatorJsonViewer",
    "FormEventsJsonViewer",
    "FormManagerJsonViewer",
    "FormEvents",
    "FormEventsTimers",
    "FormManager"
}

for _, className in ipairs(LOAD_ORDER) do
    loadEmbeddedClass(className)
end

if _G.Classes.FormManager and _G.Classes.FormManager.form then
    pcall(function() _G.Classes.FormManager.form.destroy() end)
    _G.Classes.FormManager.form = nil
end

if _G.Classes.FormManagerJsonViewer and _G.Classes.FormManagerJsonViewer.form then
    pcall(function() _G.Classes.FormManagerJsonViewer.form.destroy() end)
    _G.Classes.FormManagerJsonViewer.form = nil
end

if _G.Classes.FormCreator and _G.Classes.FormCreator.build then
    local activeConfigForm = _G.Classes.FormCreator:build()

    if _G.Classes.FormCreatorJsonViewer and _G.Classes.FormCreatorJsonViewer.build then
        local activeJsonForm = _G.Classes.FormCreatorJsonViewer:build(activeConfigForm)
        _G.Classes.FormManagerJsonViewer:init(activeJsonForm)

        activeJsonForm.Position = "poDesigned"
        activeJsonForm.Left = -32000
        activeJsonForm.Top = -32000
        activeJsonForm:show()

        _G.Classes.FormManagerJsonViewer:preLoadJsonString()

        activeJsonForm:hide()
        activeJsonForm.Position = "poOwnerFormCenter"
    end

    _G.Classes.FormManager.allowClose = false
    _G.Classes.FormManager:init(activeConfigForm)
    activeConfigForm:show()

    _G.IsFormReady = true

    if _G.Classes.Console and _G.Classes.Console.lstConsole then
        if #_G.BootLogs > 0 then
            _G.Classes.Console.system("Boot logs (" .. #_G.BootLogs .. "):")
            for _, msg in ipairs(_G.BootLogs) do
                _G.Classes.Console.log(msg)
            end
        end

        if #_G.BootErrors > 0 then
            _G.Classes.Console.error("Boot errors (" .. #_G.BootErrors .. "):")
            for _, err in ipairs(_G.BootErrors) do
                _G.Classes.Console.error(err)
            end
        end

        _G.Classes.Console.system("PES6 Statistics ready. Type /help to see available commands.")
    end
else
    error("Failed to locate FormCreator or its build method.")
end

_G.Classes.FormCreator = nil
_G.Classes.FormCreatorJsonViewer = nil
collectgarbage("collect")