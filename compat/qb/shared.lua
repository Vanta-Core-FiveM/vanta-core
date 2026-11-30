-- QBCore compatibility helpers, shared by the client and server bridges.
-- Everything here is a no-op when VantaCore.Config.Compat.QBCore is false.

VantaCompat = {}
VantaCompat.Enabled = VantaCore.Config.Compat.QBCore == true

-- Old names that don't follow the plain 'Vanta:' -> 'QBCore:' rule.
local legacyOverrides = {
    ['Vanta:Client:DrawText']   = 'qb-core:client:DrawText',
    ['Vanta:Client:ChangeText'] = 'qb-core:client:ChangeText',
    ['Vanta:Client:HideText']   = 'qb-core:client:HideText',
    ['Vanta:Client:KeyPressed'] = 'qb-core:client:KeyPressed',
}

--- Returns the QBCore-era name of a Vanta event, e.g. 'Vanta:Notify' -> 'QBCore:Notify'.
--- @param name string
--- @return string
function VantaCompat.LegacyName(name)
    return legacyOverrides[name] or (name:gsub('^Vanta:', 'QBCore:'))
end

--- Registers a net event the core handles. With compat on, the same handler is also registered
--- under the legacy name so resources that still trigger 'QBCore:...' reach it with `source` intact.
--- @param name string
--- @param handler function
function VantaCompat.RegisterNetEvent(name, handler)
    RegisterNetEvent(name, handler)
    if VantaCompat.Enabled then
        RegisterNetEvent(VantaCompat.LegacyName(name), handler)
    end
end

--- Mirrors events between their Vanta and legacy names in both directions, so a listener on either
--- name hears an event fired under the other. A per-event guard stops the mirror from looping.
--- Only for events nobody cancels: a cancel on the mirrored copy does not reach the original.
--- @param names string[] Vanta event names
--- @param networked boolean also accept the legacy name as a net event (client side only)
function VantaCompat.MirrorEvents(names, networked)
    if not VantaCompat.Enabled then return end
    local register = networked and RegisterNetEvent or AddEventHandler
    for i = 1, #names do
        local vantaName = names[i]
        local legacyName = VantaCompat.LegacyName(vantaName)
        local mirroring = false

        register(vantaName, function(...)
            if mirroring then return end
            mirroring = true
            TriggerEvent(legacyName, ...)
            mirroring = false
        end)

        register(legacyName, function(...)
            if mirroring then return end
            mirroring = true
            TriggerEvent(vantaName, ...)
            mirroring = false
        end)
    end
end
