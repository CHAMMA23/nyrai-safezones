local config = require 'config.client'

local playerState = LocalPlayer.state

local zones = {}

---@param toggle boolean
local function setInGreenzone(toggle)
    if playerState.inGreenzone == toggle then
        return
    end

    playerState.inGreenzone = toggle

    SetLocalPlayerAsGhost(toggle)
    SetGhostedEntityAlpha(254)
end

exports('setInGreenzone', setInGreenzone)

local function onEnter()
    setInGreenzone(true)
end

local function onExit()
    setInGreenzone(false)

    for _, playerIndex in pairs(GetActivePlayers()) do
        local playerPed = GetPlayerPed(playerIndex)
        if playerPed ~= 0 then
            ResetEntityAlpha(playerPed)
        end
    end
end

local function inside()
    for _, playerIndex in pairs(GetActivePlayers()) do
        if playerIndex ~= cache.playerId then
            local playerPed = GetPlayerPed(playerIndex)
            if playerPed ~= 0 then
                SetEntityAlpha(playerPed, 255, false)
            end
        end
    end
end

local function createZones()
    for i = 1, #config do
        local zone = config[i]

        zones[#zones + 1] = lib.zones.poly({
            thickness = zone.polyZone.thickness,
            points = zone.polyZone.points,
            debug = zone.polyZone.debug,
            label = zone.label,
            onEnter = onEnter,
            onExit = onExit,
            inside = inside,
        })
    end
end

AddEventHandler('core:onPlayerLoaded', function()
    createZones()
end)

---@param resource string
AddEventHandler('onClientResourceStart', function(resource)
    if resource ~= cache.resource then
        return
    end

    if not playerState.isLoaded then
        return
    end

    createZones()
end)

---@param resource string
AddEventHandler('onResourceStop', function(resource)
    if resource ~= cache.resource then
        return
    end

    for i = 1, #zones do
        zones[i]:remove()
    end
end)

AddStateBagChangeHandler('inGreenzone', ('player:%s'):format(cache.serverId), function(_, _, value)
    if type(value) ~= 'boolean' then
        return
    end

    playerState.pvpAllowed = not value
end)
