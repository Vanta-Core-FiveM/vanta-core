-- Event Handler

AddEventHandler('chatMessage', function(_, _, message)
    if string.sub(message, 1, 1) == '/' then
        CancelEvent()
        return
    end
end)

AddEventHandler('playerDropped', function(reason)
    local src = source
    if not VantaCore.Players[src] then return end
    local player = VantaCore.Players[src]
    TriggerEvent(VantaCore.Config.Integrations.LogEvent, 'joinleave', 'Dropped', 'red', '**' .. GetPlayerName(src) .. '** (' .. player.PlayerData.license .. ') left..' .. '\n **Reason:** ' .. reason)
    player.Functions.Save()
    TriggerEvent('Vanta:Server:PlayerDropped', src)
    TriggerEvent('Vanta:Server:OnPlayerUnload', src)
    VantaCore.Player_Buckets[player.PlayerData.license] = nil
    VantaCore.PlayersByCitizenId[player.PlayerData.citizenid] = nil
    VantaCore.Players[src] = nil
end)

AddEventHandler('onResourceStop', function(resName)
    for i, v in pairs(VantaCore.UsableItems) do
        if v.resource == resName then
            VantaCore.UsableItems[i] = nil
        end
    end
end)

-- Player Connecting
local readyFunction = MySQL.ready
local databaseConnected, bansTableExists = readyFunction == nil, readyFunction == nil
if readyFunction ~= nil then
    MySQL.ready(function()
        databaseConnected = true

        local DatabaseInfo = VantaCore.Functions.GetDatabaseInfo()
        if not DatabaseInfo or not DatabaseInfo.exists then return end

        local result = MySQL.query.await('SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = ? AND TABLE_NAME = "bans";', { DatabaseInfo.database })
        if result and result[1] then
            bansTableExists = true
        end
    end)
end

local function onPlayerConnecting(name, _, deferrals)
    local src = source
    deferrals.defer()

    local canJoinClosed = IsPlayerAceAllowed(src, 'vanta.join') or (VantaCompat.Enabled and IsPlayerAceAllowed(src, 'qbadmin.join'))
    if VantaCore.Config.Server.Closed and not canJoinClosed then
        return deferrals.done(VantaCore.Config.Server.ClosedReason)
    end

    if not databaseConnected then
        return deferrals.done(Lang:t('error.connecting_database_error'))
    end

    if VantaCore.Config.Server.Whitelist then
        Wait(0)
        deferrals.update(string.format(Lang:t('info.checking_whitelisted'), name))
        if not VantaCore.Functions.IsWhitelisted(src) then
            return deferrals.done(Lang:t('error.not_whitelisted'))
        end
    end

    Wait(0)
    deferrals.update(string.format('Hello %s. Your license is being checked', name))
    local license = VantaCore.Functions.GetIdentifier(src, 'license')

    if not license then
        return deferrals.done(Lang:t('error.no_valid_license'))
    elseif VantaCore.Config.Server.CheckDuplicateLicense and VantaCore.Functions.IsLicenseInUse(license) then
        return deferrals.done(Lang:t('error.duplicate_license'))
    end

    Wait(0)
    deferrals.update(string.format(Lang:t('info.checking_ban'), name))

    if not bansTableExists then
        return deferrals.done(Lang:t('error.ban_table_not_found'))
    end

    local success, isBanned, reason = pcall(VantaCore.Functions.IsPlayerBanned, src)
    if not success then return deferrals.done(Lang:t('error.connecting_database_error')) end
    if isBanned then return deferrals.done(reason) end

    Wait(0)
    deferrals.update(string.format(Lang:t('info.join_server'), name))
    deferrals.done()
    -- Shared data changed at runtime is sent when the character loads (see server/exports.lua).
end

AddEventHandler('playerConnecting', onPlayerConnecting)

-- Open & Close Server (prevents players from joining)

VantaCompat.RegisterNetEvent('Vanta:Server:CloseServer', function(reason)
    local src = source
    if VantaCore.Functions.HasPermission(src, 'admin') then
        reason = reason or 'No reason specified'
        VantaCore.Config.Server.Closed = true
        VantaCore.Config.Server.ClosedReason = reason
        for k in pairs(VantaCore.Players) do
            if not VantaCore.Functions.HasPermission(k, VantaCore.Config.Server.WhitelistPermission) then
                VantaCore.Functions.Kick(k, reason, nil, nil)
            end
        end
    else
        VantaCore.Functions.Kick(src, Lang:t('error.no_permission'), nil, nil)
    end
end)

VantaCompat.RegisterNetEvent('Vanta:Server:OpenServer', function()
    local src = source
    if VantaCore.Functions.HasPermission(src, 'admin') then
        VantaCore.Config.Server.Closed = false
    else
        VantaCore.Functions.Kick(src, Lang:t('error.no_permission'), nil, nil)
    end
end)

-- Callback Events --

-- Client Callback
RegisterNetEvent('Vanta:Server:TriggerClientCallback', function(requestId, ...)
    local pending = VantaCore.ClientCallbacks[requestId]
    -- Only the player the request went to may answer it.
    if not pending or pending.source ~= tonumber(source) then return end
    VantaCore.ClientCallbacks[requestId] = nil

    pending.promise:resolve(table.pack(...))
    if pending.callback then
        pending.callback(...)
    end
end)

-- Server Callback
RegisterNetEvent('Vanta:Server:TriggerCallback', function(name, requestId, ...)
    local src = source
    local handler = VantaCore.ServerCallbacks[name]
    local answered = false
    local function respond(...)
        if answered then return end -- a handler calling cb twice must not answer a later request
        answered = true
        TriggerClientEvent('Vanta:Client:TriggerCallback', src, requestId, ...)
    end

    if not handler then
        -- Answer with nil so the client isn't left waiting forever.
        VantaCore.ShowError(GetCurrentResourceName(), ('Player %s called unknown server callback "%s"'):format(src, tostring(name)))
        return respond()
    end

    handler(src, respond, ...)
end)

-- Player

-- Hunger/thirst drain and the periodic save run on the server. They used to be driven by a client
-- event, so a modified client could stop sending it and never get hungry or thirsty.
CreateThread(function()
    local interval = VantaCore.Config.UpdateInterval * 60 * 1000
    while true do
        Wait(interval)
        local sources = VantaCore.Functions.GetPlayers() -- snapshot: players can leave while we wait below
        for i = 1, #sources do
            local src = sources[i]
            local player = VantaCore.Players[src]
            if player then
                local metadata = player.PlayerData.metadata
                metadata.hunger = math.max(0, (metadata.hunger or 100) - VantaCore.Config.Player.HungerRate)
                metadata.thirst = math.max(0, (metadata.thirst or 100) - VantaCore.Config.Player.ThirstRate)
                player.Functions.UpdateClient('metadata', metadata)
                TriggerClientEvent('hud:client:UpdateNeeds', src, metadata.hunger, metadata.thirst)
                player.Functions.Save()
                Wait(10) -- spread saves out so a full server doesn't encode and queue every player in one tick
            end
        end
    end
end)

-- Kept so resources that trigger it can still request a save. It no longer changes hunger/thirst.
local saveCooldowns = {}
VantaCompat.RegisterNetEvent('Vanta:UpdatePlayer', function()
    local src = source
    local now = GetGameTimer()
    if saveCooldowns[src] and (now - saveCooldowns[src]) < 10000 then return end
    saveCooldowns[src] = now
    local Player = VantaCore.Functions.GetPlayer(src)
    if not Player then return end
    Player.Functions.Save()
end)

AddEventHandler('playerDropped', function()
    saveCooldowns[source] = nil
end)

VantaCompat.RegisterNetEvent('Vanta:ToggleDuty', function()
    local src = source
    local Player = VantaCore.Functions.GetPlayer(src)
    if not Player then return end
    if Player.PlayerData.job.onduty then
        Player.Functions.SetJobDuty(false)
        TriggerClientEvent('Vanta:Notify', src, Lang:t('info.off_duty'))
    else
        Player.Functions.SetJobDuty(true)
        TriggerClientEvent('Vanta:Notify', src, Lang:t('info.on_duty'))
    end

    TriggerEvent('Vanta:Server:SetDuty', src, Player.PlayerData.job.onduty)
    TriggerClientEvent('Vanta:Client:SetDuty', src, Player.PlayerData.job.onduty)
end)

VantaCompat.RegisterNetEvent('Vanta:Server:OnPlayerLoaded', function()
    local src = source
    local player = VantaCore.Players[src]
    if not player then return end
    player.spawned = true -- from now on saves use the live position (see getSavePosition in server/player.lua)
    TriggerClientEvent('Vanta:Client:OnPlayerLoaded', src)
end)

-- Central server-side data change handler — re-fires legacy events for backward compat
AddEventHandler('Vanta:Server:OnPlayerUpdated', function(src, key, val)
    if key == 'job' then
        TriggerEvent('Vanta:Server:OnJobUpdate', src, val)
    elseif key == 'gang' then
        TriggerEvent('Vanta:Server:OnGangUpdate', src, val)
    elseif key == 'all' then
        TriggerEvent('Vanta:Server:OnJobUpdate', src, val.job)
        TriggerEvent('Vanta:Server:OnGangUpdate', src, val.gang)
    end
end)

-- BaseEvents

-- Vehicles
RegisterServerEvent('baseevents:enteringVehicle', function(veh, seat, modelName)
    local src = source
    local data = {
        vehicle = veh,
        seat = seat,
        name = modelName,
        event = 'Entering'
    }
    TriggerClientEvent('Vanta:Client:VehicleInfo', src, data)
end)

RegisterServerEvent('baseevents:enteredVehicle', function(veh, seat, modelName)
    local src = source
    local data = {
        vehicle = veh,
        seat = seat,
        name = modelName,
        event = 'Entered'
    }
    TriggerClientEvent('Vanta:Client:VehicleInfo', src, data)
end)

RegisterServerEvent('baseevents:enteringAborted', function()
    local src = source
    TriggerClientEvent('Vanta:Client:AbortVehicleEntering', src)
end)

RegisterServerEvent('baseevents:leftVehicle', function(veh, seat, modelName)
    local src = source
    local data = {
        vehicle = veh,
        seat = seat,
        name = modelName,
        event = 'Left'
    }
    TriggerClientEvent('Vanta:Client:VehicleInfo', src, data)
end)

-- Non-Chat Command Calling (ex: qb-adminmenu)

VantaCompat.RegisterNetEvent('Vanta:CallCommand', function(command, args)
    local src = source
    local cmd = type(command) == 'string' and VantaCore.Commands.List[command]
    if not cmd then return end
    if type(args) ~= 'table' then args = {} end -- clients sending no args used to error on args[#...]
    local Player = VantaCore.Functions.GetPlayer(src)
    if not Player then return end
    if not VantaCore.Functions.HasPermission(src, 'command.' .. cmd.name) then
        return TriggerClientEvent('Vanta:Notify', src, Lang:t('error.no_access'), 'error')
    end
    if cmd.argsrequired and #cmd.arguments ~= 0 and not args[#cmd.arguments] then
        return TriggerClientEvent('Vanta:Notify', src, Lang:t('error.missing_args2'), 'error')
    end
    cmd.callback(src, args)
end)

-- Use this for player vehicle spawning
-- Vehicle server-side spawning callback (netId)
-- use the netid on the client with the NetworkGetEntityFromNetworkId native
-- convert it to a vehicle via the NetToVeh native
VantaCore.Functions.CreateCallback('Vanta:Server:SpawnVehicle', function(source, cb, model, coords, warp)
    local veh = VantaCore.Functions.SpawnVehicle(source, model, coords, warp)
    cb(DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil)
end)

-- Use this for long distance vehicle spawning
-- vehicle server-side spawning callback (netId)
-- use the netid on the client with the NetworkGetEntityFromNetworkId native
-- convert it to a vehicle via the NetToVeh native
VantaCore.Functions.CreateCallback('Vanta:Server:CreateVehicle', function(source, cb, model, coords, warp)
    local veh = VantaCore.Functions.CreateAutomobile(source, model, coords, warp)
    cb(DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil)
end)

--VantaCore.Functions.CreateCallback('Vanta:HasItem', function(source, cb, items, amount)
-- https://github.com/qbcore-framework/qb-inventory/blob/e4ef156d93dd1727234d388c3f25110c350b3bcf/server/main.lua#L2066
--end)
