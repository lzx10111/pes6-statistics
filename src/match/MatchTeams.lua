local Data = _G.Classes.Data
local Address = _G.Classes.Address
local Substitutions = _G.Classes.Substitutions

local MatchTeams = {
    home = {},
    away = {}
}
MatchTeams.__index = MatchTeams

setmetatable(MatchTeams, { __index = Data })

local HOME_NAME_ADDR = Address:create("010CF380", { 0 }, { 1 }, 0)
local AWAY_NAME_ADDR = Address:create("010CF3B1", { 0 }, { 1 }, 0)

function MatchTeams:setData()
    Substitutions:setData()

    self.home = self:getTeamData("home")
    self.away = self:getTeamData("away")
end

function MatchTeams:getSimpleName()
    return "MatchTeams"
end

function MatchTeams:readTeamName(addrObj)
    local rawName = readString(addrObj.address, 20) or ""
    return rawName:match("^([^%z]+)") or ""
end

function MatchTeams:getStartingLineup(side)
    local subsBaseAddress = nil

    if side == "home" and Substitutions.home and Substitutions.home.listAddress then
        subsBaseAddress = Substitutions.home.listAddress.address
    elseif side == "away" and Substitutions.away and Substitutions.away.listAddress then
        subsBaseAddress = Substitutions.away.listAddress.address
    end

    if not subsBaseAddress then
        return {}
    end

    local lineupAddress = Address.add(subsBaseAddress, -75)
    return self:getArrayFromAddress(lineupAddress, 11, 1, 1)
end

function MatchTeams:getTeamData(side)
    local nameAddr = (side == "away") and AWAY_NAME_ADDR or HOME_NAME_ADDR

    return {
        name           = self:readTeamName(nameAddr),
        startingLineup = self:getStartingLineup(side)
    }
end

return MatchTeams