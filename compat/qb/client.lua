-- Client side of the QBCore compatibility bridge. See compat/qb/shared.lua.
if not VantaCompat.Enabled then return end

-- Every client event the core fires or handles that other resources may listen to or trigger.
-- The server sends each one once, under its Vanta name, and the mirror re-fires it locally under
-- the QBCore name (and the other way round), so nothing is sent over the network twice.
VantaCompat.MirrorEvents({
    -- player lifecycle and data
    'Vanta:Client:OnPlayerLoaded',
    'Vanta:Client:OnPlayerUnload',
    'Vanta:Client:OnPlayerUpdated',
    'Vanta:Player:SetPlayerData',
    'Vanta:Client:OnJobUpdate',
    'Vanta:Client:OnGangUpdate',
    'Vanta:Client:OnMoneyChange',
    'Vanta:Client:SetDuty',
    'Vanta:Client:PvpHasToggled',
    -- shared data
    'Vanta:Client:UpdateObject',
    'Vanta:Client:OnSharedUpdate',
    'Vanta:Client:OnSharedUpdateMultiple',
    -- vehicles
    'Vanta:Client:EnteringVehicle',
    'Vanta:Client:EnteredVehicle',
    'Vanta:Client:LeftVehicle',
    'Vanta:Client:AbortVehicleEntering',
    -- UI
    'Vanta:Notify',
    'Vanta:Client:DrawText',
    'Vanta:Client:ChangeText',
    'Vanta:Client:HideText',
    'Vanta:Client:KeyPressed',
    -- admin commands (qb-adminmenu triggers these directly)
    'Vanta:Command:TeleportToPlayer',
    'Vanta:Command:TeleportToCoords',
    'Vanta:Command:GoToMarker',
    'Vanta:Command:SpawnVehicle',
    'Vanta:Command:DeleteVehicle',
    'Vanta:Command:ShowMe3D',
}, true)
