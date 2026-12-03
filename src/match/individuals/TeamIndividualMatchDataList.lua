local Data = _G.Classes.Data
local Address = _G.Classes.Address
local Substitutions = _G.Classes.Substitutions
local PlayerMatchStats = _G.Classes.PlayerMatchStats

local TeamIndividualMatchDataList = {}
TeamIndividualMatchDataList.__index = TeamIndividualMatchDataList

setmetatable(TeamIndividualMatchDataList, { __index = Data })

function TeamIndividualMatchDataList:new(o)
    o = o or {}
    setmetatable(o, self)

    return o
end

function TeamIndividualMatchDataList:setData()
    Substitutions:setData()

    self.playersMatchStats = self:getPlayersMatchStats()
end

function TeamIndividualMatchDataList:getSimpleName()
    return "TeamIndividualMatchDataList"
end

function TeamIndividualMatchDataList:ignoredFields()
    return { "address" }
end

function TeamIndividualMatchDataList:getPlayersMatchStats()
    local totalSubstitutions = 0

    if self.side == "home" and Substitutions.home then
        totalSubstitutions = Substitutions.home.totalSubstitutions
    elseif self.side == "away" and Substitutions.away then
        totalSubstitutions = Substitutions.away.totalSubstitutions
    end

    local totalPlayers = 11 + totalSubstitutions
    local actualAddress = self.baseAddress
    local arr = {}

    for i = 1, totalPlayers do
        if i == 1 then
            arr[i] = PlayerMatchStats:new({ baseAddress = actualAddress, isGoalkeeper = true })
        else
            arr[i] = PlayerMatchStats:new({ baseAddress = actualAddress })
        end

        arr[i]:setData()
        actualAddress = Address.add(actualAddress, 104)
    end

    return arr
end

return TeamIndividualMatchDataList