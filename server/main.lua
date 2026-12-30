-- NYRA-I safezones: the server decides safezone membership from player positions,
-- using the same polygons as the client. Clients cannot toggle it.
local zones = require 'config.client'

local function inside(points, x, y)
    local hit, j = false, #points
    for i = 1, #points do
        local pi, pj = points[i], points[j]
        if ((pi.y > y) ~= (pj.y > y)) and (x < (pj.x - pi.x) * (y - pi.y) / (pj.y - pi.y) + pi.x) then
            hit = not hit
        end
        j = i
    end
    return hit
end

local function zoneAt(coords)
    for _, zone in ipairs(zones) do
        local poly = zone.polyZone
        local baseZ = poly.points[1].z
        local half = (poly.thickness or 4.0) / 2
        if coords.z >= baseZ - half and coords.z <= baseZ + half and inside(poly.points, coords.x, coords.y) then
            return zone.label
        end
    end
end

exports('IsInSafezone', function(src) return Player(src).state.inSafezone == true end)
exports('GetZoneAt', zoneAt)

CreateThread(function()
    while true do
        Wait(1000)
        for _, id in ipairs(GetPlayers()) do
            local src = tonumber(id)
            local state = Player(src).state
            -- Activities manage their own pvp state; only free roam in the main world is zoned.
            if not state.activityOwner and GetPlayerRoutingBucket(src) == 0 and state.isLoaded ~= false then
                local ped = GetPlayerPed(src)
                if ped ~= 0 and DoesEntityExist(ped) then
                    local safe = zoneAt(GetEntityCoords(ped)) ~= nil
                    if state.inSafezone ~= safe then state:set('inSafezone', safe, true) end
                    if state.pvpAllowed ~= (not safe) then state:set('pvpAllowed', not safe, true) end
                end
            end
        end
    end
end)
