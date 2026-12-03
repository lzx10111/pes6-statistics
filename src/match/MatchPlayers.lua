local Data = _G.Classes.Data
local Address = _G.Classes.Address

local MatchPlayers = {
    home = {},
    away = {}
}
MatchPlayers.__index = MatchPlayers

setmetatable(MatchPlayers, { __index = Data })

local PLAYERS_BASE_ADDR = Address:create("03BCF550", { 0 }, { 1 }, 0)
local PLAYER_STRUCT_SIZE = 0x348
local NAME_OFFSET = 0x138
local TEAM_SLOT_COUNT = 32

function MatchPlayers:setData()
    self.home = self:getTeamPlayers(0)
    self.away = self:getTeamPlayers(TEAM_SLOT_COUNT)
end

function MatchPlayers:getSimpleName()
    return "MatchPlayers"
end

function MatchPlayers:readPlayerName(playerBaseDec)
    local nameAddrHex = string.format("%X", playerBaseDec + NAME_OFFSET)
    local rawName = readString(nameAddrHex, 32) or ""
    return rawName:match("^([^%z]+)") or ""
end

function MatchPlayers:getTeamPlayers(startSlot)
    local players = {}
    local baseDec = tonumber(PLAYERS_BASE_ADDR.address, 16) or 0

    for i = 0, TEAM_SLOT_COUNT - 1 do
        local slotIndex = startSlot + i
        local playerBaseDec = baseDec + (slotIndex * PLAYER_STRUCT_SIZE)
        local playerBaseHex = string.format("%X", playerBaseDec)

        local shirtAddr = Address:create(playerBaseHex, { 0 }, { 1 }, 0)
        local rawShirt = shirtAddr:readFieldByIndex(1) or 255
        local name = self:readPlayerName(playerBaseDec)

        if rawShirt ~= 255 and name ~= "" and name ~= "No registrado" then
            table.insert(players, {
                id          = i,
                slotIndex   = slotIndex,
                shirtNumber = rawShirt + 1,
                name        = name
            })
        end
    end

    return players
end

function MatchPlayers:findPlayer(side, playerId)
    local list = (side == "away") and self.away or self.home
    if not list then return nil end

    for _, player in ipairs(list) do
        if player.id == playerId then
            return player
        end
    end
    return nil
end

return MatchPlayers