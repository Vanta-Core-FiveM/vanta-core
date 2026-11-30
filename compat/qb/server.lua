-- Server side of the QBCore compatibility bridge. See compat/qb/shared.lua.
if not VantaCompat.Enabled then return end

-- Server-local events the core fires (or that other resources fire for each other).
-- Net events clients send to the core are aliased where they are registered, via VantaCompat.RegisterNetEvent.
-- Vanta:Server:PreCommandExecution is handled in server/commands.lua because it can be cancelled.
VantaCompat.MirrorEvents({
    'Vanta:Server:PlayerLoaded',
    'Vanta:Server:PlayerDropped',
    'Vanta:Server:OnPlayerUnload',
    'Vanta:Server:OnPlayerUpdated',
    'Vanta:Server:OnJobUpdate',
    'Vanta:Server:OnGangUpdate',
    'Vanta:Server:OnMoneyChange',
    'Vanta:Server:SetDuty',
    'Vanta:Server:UpdateObject',
    'Vanta:Player:SetPlayerData',
}, false)

-- Existing server.cfg files grant 'qbcore.<group>'. Make each of those principals inherit the
-- matching 'vanta.<group>' so old `add_principal identifier.license:xxx qbcore.admin` lines keep working.
CreateThread(function()
    local permissions = VantaCore.Config.Server.Permissions
    for i = 1, #permissions do
        local permission = permissions[i]
        ExecuteCommand(('add_principal qbcore.%s vanta.%s'):format(permission, permission))
    end
end)
