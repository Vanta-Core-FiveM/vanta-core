VantaCore.Functions = {}
VantaCore.Player_Buckets = {}
VantaCore.Entity_Buckets = {}
VantaCore.UsableItems = {}

-- Getters
-- Get your player first and then trigger a function on them
-- ex: local player = VantaCore.Functions.GetPlayer(source)
-- ex: local example = player.Functions.functionname(parameter)
---Gets the coordinates of an entity
---@param entity number
---@return vector4
function VantaCore.Functions.GetCoords(entity)
    local coords = GetEntityCoords(entity, false)
    local heading = GetEntityHeading(entity)
    return vector4(coords.x, coords.y, coords.z, heading)
end

---Gets player identifier of the given type
---@param source any
---@param idtype string
---@return string?
function VantaCore.Functions.GetIdentifier(source, idtype)
    if GetConvarInt('sv_fxdkMode', 0) == 1 then return 'license:fxdk' end
    return GetPlayerIdentifierByType(source, idtype or 'license')
end

---Gets a players server id (source). Returns 0 if no player is found.
---@param identifier string
---@return number
function VantaCore.Functions.GetSource(identifier)
    -- Licenses are already on each loaded player, so match those without calling natives.
    for src, player in pairs(VantaCore.Players) do
        if player.PlayerData.license == identifier then
            return src
        end
    end
    -- A loaded player's license always equals PlayerData.license (checked at login), so a miss here is final.
    if type(identifier) == 'string' and identifier:sub(1, 8) == 'license:' then
        return 0
    end
    for src, _ in pairs(VantaCore.Players) do
        local idens = GetPlayerIdentifiers(src)
        for _, id in pairs(idens) do
            if identifier == id then
                return src
            end
        end
    end
    return 0
end

---Get player with given server id (source)
---@param source any
---@return table
function VantaCore.Functions.GetPlayer(source)
    if tonumber(source) ~= nil then -- If a number is a string ("1"), this will still correctly identify the index to use.
        return VantaCore.Players[tonumber(source)]
    else
        return VantaCore.Players[VantaCore.Functions.GetSource(source)]
    end
end

---Get player by citizen id
---@param citizenid string
---@return table?
function VantaCore.Functions.GetPlayerByCitizenId(citizenid)
    return VantaCore.PlayersByCitizenId[citizenid]
end

---Get offline player by citizen id
---@param citizenid string
---@return table?
function VantaCore.Functions.GetOfflinePlayerByCitizenId(citizenid)
    return VantaCore.Player.GetOfflinePlayer(citizenid)
end

---Get player by license
---@param license string
---@return table?
function VantaCore.Functions.GetPlayerByLicense(license)
    return VantaCore.Player.GetPlayerByLicense(license)
end

---Get player by phone number
---@param number number
---@return table?
function VantaCore.Functions.GetPlayerByPhone(number)
    for _, Player in pairs(VantaCore.Players) do
        if Player.PlayerData.charinfo.phone == number then
            return Player
        end
    end
    return nil
end

---Get player by account id
---@param account string
---@return table?
function VantaCore.Functions.GetPlayerByAccount(account)
    for _, Player in pairs(VantaCore.Players) do
        if Player.PlayerData.charinfo.account == account then
            return Player
        end
    end
    return nil
end

---Get player passing property and value to check exists
---@param property string
---@param value string
---@return table?
function VantaCore.Functions.GetPlayerByCharInfo(property, value)
    for _, Player in pairs(VantaCore.Players) do
        local charinfo = Player.PlayerData.charinfo
        if charinfo[property] ~= nil and charinfo[property] == value then
            return Player
        end
    end
    return nil
end

---Get all players. Returns the server ids of all players.
---@return table
function VantaCore.Functions.GetPlayers()
    local sources = {}
    for k in pairs(VantaCore.Players) do
        sources[#sources + 1] = k
    end
    return sources
end

---Will return an array of Vanta Player class instances
---unlike the GetPlayers() wrapper which only returns IDs
---@return table
function VantaCore.Functions.GetQBPlayers()
    return VantaCore.Players
end

--- Gets a list of all online players of a specified job or job type and the number
--- @param job string
--- @param checkOnDuty boolean If true, only players on duty will be returned
function VantaCore.Functions.GetPlayersByJob(job, checkOnDuty)
    local players = {}
    local count = 0
    for src, Player in pairs(VantaCore.Players) do
        local playerData = Player.PlayerData
        if playerData.job.name == job or playerData.job.type == job then
            if checkOnDuty then
                if playerData.job.onduty then
                    players[#players + 1] = src
                    count += 1
                end
            else
                players[#players + 1] = src
                count += 1
            end
        end
    end
    return players, count
end

---Gets a list of all on duty players of a specified job and the number
---@param job string
---@return table, number
function VantaCore.Functions.GetPlayersOnDuty(job)
    local players, count = VantaCore.Functions.GetPlayersByJob(job, true)
    return players, count
end

---Returns only the amount of players on duty for the specified job
---@param job string
---@return number
function VantaCore.Functions.GetDutyCount(job)
    local _, count = VantaCore.Functions.GetPlayersByJob(job, true)
    return count
end

--- @param source number source player's server ID.
--- @param coords vector The coordinates to calculate the distance from. Can be a table with x, y, z fields or a vector3. If not provided, the source player's Ped's coordinates are used.
--- @return string closestPlayer - The Player that is closest to the source player (or the provided coordinates). Returns -1 if no Players are found.
--- @return number closestDistance - The distance to the closest Player. Returns -1 if no Players are found.
function VantaCore.Functions.GetClosestPlayer(source, coords)
    local ped = GetPlayerPed(source)
    local players = GetPlayers()
    local closestDistance, closestPlayer = -1, -1
    if coords then coords = type(coords) == 'table' and vector3(coords.x, coords.y, coords.z) or coords end
    if not coords then coords = GetEntityCoords(ped) end
    for i = 1, #players do
        local playerId = players[i]
        local playerPed = GetPlayerPed(playerId)
        if playerPed ~= ped then
            local playerCoords = GetEntityCoords(playerPed)
            local distance = #(playerCoords - coords)
            if closestDistance == -1 or distance < closestDistance then
                closestPlayer = playerId
                closestDistance = distance
            end
        end
    end
    return closestPlayer, closestDistance
end

--- @param source number source player's server ID.
--- @param coords vector The coordinates to calculate the distance from. Can be a table with x, y, z fields or a vector3. If not provided, the source player's Ped's coordinates are used.
--- @return number closestObject - The Object that is closest to the source player (or the provided coordinates). Returns -1 if no Objects are found.
--- @return number closestDistance - The distance to the closest Object. Returns -1 if no Objects are found.
function VantaCore.Functions.GetClosestObject(source, coords)
    local ped = GetPlayerPed(source)
    local objects = GetAllObjects()
    local closestDistance, closestObject = -1, -1
    if coords then coords = type(coords) == 'table' and vector3(coords.x, coords.y, coords.z) or coords end
    if not coords then coords = GetEntityCoords(ped) end
    for i = 1, #objects do
        local objectCoords = GetEntityCoords(objects[i])
        local distance = #(objectCoords - coords)
        if closestDistance == -1 or closestDistance > distance then
            closestObject = objects[i]
            closestDistance = distance
        end
    end
    return closestObject, closestDistance
end

--- @param source number source player's server ID.
--- @param coords vector The coordinates to calculate the distance from. Can be a table with x, y, z fields or a vector3. If not provided, the source player's Ped's coordinates are used.
--- @return number closestVehicle - The Vehicle that is closest to the source player (or the provided coordinates). Returns -1 if no Vehicles are found.
--- @return number closestDistance - The distance to the closest Vehicle. Returns -1 if no Vehicles are found.
function VantaCore.Functions.GetClosestVehicle(source, coords)
    local ped = GetPlayerPed(source)
    local vehicles = GetAllVehicles()
    local closestDistance, closestVehicle = -1, -1
    if coords then coords = type(coords) == 'table' and vector3(coords.x, coords.y, coords.z) or coords end
    if not coords then coords = GetEntityCoords(ped) end
    for i = 1, #vehicles do
        local vehicleCoords = GetEntityCoords(vehicles[i])
        local distance = #(vehicleCoords - coords)
        if closestDistance == -1 or closestDistance > distance then
            closestVehicle = vehicles[i]
            closestDistance = distance
        end
    end
    return closestVehicle, closestDistance
end

--- @param source number source player's server ID.
--- @param coords vector The coordinates to calculate the distance from. Can be a table with x, y, z fields or a vector3. If not provided, the source player's Ped's coordinates are used.
--- @return number closestPed - The Ped that is closest to the source player (or the provided coordinates). Returns -1 if no Peds are found.
--- @return number closestDistance - The distance to the closest Ped. Returns -1 if no Peds are found.
function VantaCore.Functions.GetClosestPed(source, coords)
    local ped = GetPlayerPed(source)
    local peds = GetAllPeds()
    local closestDistance, closestPed = -1, -1
    if coords then coords = type(coords) == 'table' and vector3(coords.x, coords.y, coords.z) or coords end
    if not coords then coords = GetEntityCoords(ped) end
    for i = 1, #peds do
        if peds[i] ~= ped then
            local pedCoords = GetEntityCoords(peds[i])
            local distance = #(pedCoords - coords)
            if closestDistance == -1 or closestDistance > distance then
                closestPed = peds[i]
                closestDistance = distance
            end
        end
    end
    return closestPed, closestDistance
end

-- Routing buckets (Only touch if you know what you are doing)

---Returns the objects related to buckets, first returned value is the player buckets, second one is entity buckets
---@return table, table
function VantaCore.Functions.GetBucketObjects()
    return VantaCore.Player_Buckets, VantaCore.Entity_Buckets
end

---Will set the provided player id / source into the provided bucket id
---@param source any
---@param bucket any
---@return boolean
function VantaCore.Functions.SetPlayerBucket(source, bucket)
    if source and bucket then
        local plicense = VantaCore.Functions.GetIdentifier(source, 'license')
        Player(source).state:set('instance', bucket, true)
        SetPlayerRoutingBucket(source, bucket)
        VantaCore.Player_Buckets[plicense] = { id = source, bucket = bucket }
        return true
    else
        return false
    end
end

---Will set any entity into the provided bucket, for example peds / vehicles / props / etc.
---@param entity number
---@param bucket number
---@return boolean
function VantaCore.Functions.SetEntityBucket(entity, bucket)
    if entity and bucket then
        SetEntityRoutingBucket(entity, bucket)
        VantaCore.Entity_Buckets[entity] = { id = entity, bucket = bucket }
        return true
    else
        return false
    end
end

---Will return an array of all the player ids inside the current bucket
---@param bucket number
---@return table|boolean
function VantaCore.Functions.GetPlayersInBucket(bucket)
    local curr_bucket_pool = {}
    for _, v in pairs(VantaCore.Player_Buckets) do
        if v.bucket == bucket then
            curr_bucket_pool[#curr_bucket_pool + 1] = v.id
        end
    end
    return curr_bucket_pool
end

---Will return an array of all the entities inside the current bucket
---(not for player entities, use GetPlayersInBucket for that)
---@param bucket number
---@return table|boolean
function VantaCore.Functions.GetEntitiesInBucket(bucket)
    local curr_bucket_pool = {}
    for _, v in pairs(VantaCore.Entity_Buckets) do
        if v.bucket == bucket then
            curr_bucket_pool[#curr_bucket_pool + 1] = v.id
        end
    end
    return curr_bucket_pool
end

---Server side vehicle creation with optional callback
---the CreateVehicle RPC still uses the client for creation so players must be near
---@param source any
---@param model any
---@param coords vector
---@param warp boolean
---@return number
function VantaCore.Functions.SpawnVehicle(source, model, coords, warp)
    local ped = GetPlayerPed(source)
    model = type(model) == 'string' and joaat(model) or model
    if not coords then coords = GetEntityCoords(ped) end
    local heading = coords.w and coords.w or 0.0
    local veh = CreateVehicle(model, coords.x, coords.y, coords.z, heading, true, true)
    local t = 0
    while not DoesEntityExist(veh) and t < 1000 do
        Wait(0)
        t += 1
    end
    if warp then
        t = 0
        while GetVehiclePedIsIn(ped) ~= veh and t < 100 do
            Wait(0)
            t += 1
            TaskWarpPedIntoVehicle(ped, veh, -1)
        end
    end
    t = 0
    while NetworkGetEntityOwner(veh) ~= source and t < 1000 do
        Wait(0)
        t += 1
    end
    return veh
end

---Server side vehicle creation with optional callback
---the CreateAutomobile native is still experimental but doesn't use client for creation
---doesn't work for all vehicles!
---comment
---@param source any
---@param model any
---@param coords vector
---@param warp boolean
---@return number
function VantaCore.Functions.CreateAutomobile(source, model, coords, warp)
    model = type(model) == 'string' and joaat(model) or model
    if not coords then coords = GetEntityCoords(GetPlayerPed(source)) end
    local heading = coords.w and coords.w or 0.0
    local CreateAutomobile = `CREATE_AUTOMOBILE`
    local veh = Citizen.InvokeNative(CreateAutomobile, model, coords, heading, true, true)
    local t = 0
    while not DoesEntityExist(veh) and t < 1000 do
        Wait(0)
        t += 1
    end
    if warp then TaskWarpPedIntoVehicle(GetPlayerPed(source), veh, -1) end
    return veh
end

--- New & more reliable server side native for creating vehicles
---comment
---@param source any
---@param model any
---@param vehtype any
-- The appropriate vehicle type for the model info.
-- Can be one of automobile, bike, boat, heli, plane, submarine, trailer, and (potentially), train.
-- This should be the same type as the type field in vehicles.meta.
---@param coords vector
---@param warp boolean
---@return number
function VantaCore.Functions.CreateVehicle(source, model, vehtype, coords, warp)
    model = type(model) == 'string' and joaat(model) or model
    vehtype = type(vehtype) == 'string' and tostring(vehtype) or vehtype
    if not coords then coords = GetEntityCoords(GetPlayerPed(source)) end
    local heading = coords.w and coords.w or 0.0
    local veh = CreateVehicleServerSetter(model, vehtype, coords, heading)
    local t = 0
    while not DoesEntityExist(veh) and t < 1000 do
        Wait(0)
        t += 1
    end
    if warp then TaskWarpPedIntoVehicle(GetPlayerPed(source), veh, -1) end
    return veh
end

local function payPlayer(Player)
    local job = Player.PlayerData.job
    if not job then return end
    -- A job removed from shared/jobs.lua used to crash the whole paycheck loop here.
    local jobData = VantaCore.Shared.Jobs[job.name]
    if not jobData then return end
    if not (jobData.offDutyPay or job.onduty) then return end

    local gradeData = job.grade and jobData.grades[tostring(job.grade.level)]
    local payment = tonumber(gradeData and gradeData.payment or job.payment) or 0
    if payment <= 0 then return end

    local src = Player.PlayerData.source
    if VantaCore.Config.Money.PayCheckSociety then
        local banking = exports[VantaCore.Config.Integrations.Banking]
        local balance = banking:GetAccountBalance(job.name)
        if balance ~= 0 and balance < payment then
            TriggerClientEvent('Vanta:Notify', src, Lang:t('error.company_too_poor'), 'error')
            return
        end
        if balance ~= 0 then
            banking:RemoveMoney(job.name, payment, 'Employee Paycheck')
        end
        -- a balance of 0 means the job has no society account: pay from nowhere, as before
    end

    Player.Functions.AddMoney('bank', payment, 'paycheck')
    TriggerClientEvent('Vanta:Notify', src, Lang:t('info.received_paycheck', { value = payment }))
end

CreateThread(function()
    while true do
        Wait(VantaCore.Config.Money.PayCheckTimeOut * 60 * 1000)
        local sources = VantaCore.Functions.GetPlayers() -- snapshot: players can join or leave during the waits below
        for i = 1, #sources do
            local Player = VantaCore.Players[sources[i]]
            if Player then
                local ok, err = pcall(payPlayer, Player) -- one bad player record must not stop everyone else's pay
                if not ok then VantaCore.ShowError(GetCurrentResourceName(), ('Paycheck failed for player %s: %s'):format(sources[i], err)) end
                Wait(50)
            end
        end
    end
end)

-- Callback Functions --

---Trigger Client Callback
---@param name string
---@param source any
---@param cb function
---@param ... any
-- Pending client callbacks are keyed by a unique request id. They used to be keyed by name .. source,
-- so two calls in flight at once overwrote each other ('foo1' for player 2 and 'foo' for player 12
-- were both 'foo12'), and a caller waiting on a player who left waited forever.
local nextClientRequestId = 0

function VantaCore.Functions.TriggerClientCallback(name, source, ...)
    source = tonumber(source)
    if not source then return end
    local args = table.pack(...)
    local cb, firstArg = nil, 1

    if VantaCore.Shared.IsFunction(args[1]) then
        cb, firstArg = args[1], 2
    end

    nextClientRequestId += 1
    local requestId = nextClientRequestId
    local p = promise.new()
    VantaCore.ClientCallbacks[requestId] = { source = source, callback = cb, promise = p }

    TriggerClientEvent('Vanta:Client:TriggerClientCallback', source, name, requestId, table.unpack(args, firstArg, args.n))

    if cb == nil then
        local result = Citizen.Await(p)
        return table.unpack(result, 1, result.n)
    end
end

-- Release anyone still waiting on a player who disconnected; they get nil back.
AddEventHandler('playerDropped', function()
    local src = tonumber(source)
    for requestId, pending in pairs(VantaCore.ClientCallbacks) do
        if pending.source == src then
            VantaCore.ClientCallbacks[requestId] = nil
            pending.promise:resolve(table.pack())
        end
    end
end)

---Create Server Callback
---@param name string
---@param cb function
function VantaCore.Functions.CreateCallback(name, cb)
    VantaCore.ServerCallbacks[name] = cb
end

-- Items

---Create a usable item
---@param item string
---@param data function
function VantaCore.Functions.CreateUseableItem(item, data)
    local rawFunc = nil

    if type(data) == 'table' then
        if rawget(data, '__cfx_functionReference') then
            rawFunc = data
        elseif data.cb and rawget(data.cb, '__cfx_functionReference') then
            rawFunc = data.cb
        elseif data.callback and rawget(data.callback, '__cfx_functionReference') then
            rawFunc = data.callback
        end
    elseif type(data) == 'function' then
        rawFunc = data
    end

    if rawFunc then
        VantaCore.UsableItems[item] = {
            func = rawFunc,
            resource = GetInvokingResource()
        }
    end
end

---Checks if the given item is usable
---@param item string
---@return any
function VantaCore.Functions.CanUseItem(item)
    return VantaCore.UsableItems[item]
end

---Use item
---@param source any
---@param item string
function VantaCore.Functions.UseItem(source, item)
    if GetResourceState(VantaCore.Config.Integrations.Inventory) == 'missing' then return end
    exports[VantaCore.Config.Integrations.Inventory]:UseItem(source, item)
end

---Kick Player
---@param source any
---@param reason string
---@param setKickReason boolean
---@param deferrals boolean
function VantaCore.Functions.Kick(source, reason, setKickReason, deferrals)
    reason = '\n' .. tostring(reason or '')
    if VantaCore.Config.Server.Discord ~= '' then
        reason = reason .. '\n🔸 Check our Discord for further information: ' .. VantaCore.Config.Server.Discord
    end
    if setKickReason then
        setKickReason(reason)
    end
    CreateThread(function()
        if deferrals then
            deferrals.update(reason)
            Wait(2500)
        end
        -- The old version looped forever when called without a source, and spawned a new thread every
        -- 100 ms until the player was gone. Retry the drop a bounded number of times instead.
        if not source then return end
        for _ = 1, 10 do
            if not DoesPlayerExist(tostring(source)) then return end
            DropPlayer(source, reason)
            Wait(500)
        end
    end)
end

---Check if player is whitelisted, kept like this for backwards compatibility or future plans
---@param source any
---@return boolean
function VantaCore.Functions.IsWhitelisted(source)
    if not VantaCore.Config.Server.Whitelist then return true end
    if VantaCore.Functions.HasPermission(source, VantaCore.Config.Server.WhitelistPermission) then return true end
    return false
end

-- Setting & Removing Permissions

---Add permission for player
---@param source any
---@param permission string
function VantaCore.Functions.AddPermission(source, permission)
    if not IsPlayerAceAllowed(source, permission) then
        ExecuteCommand(('add_principal player.%s vanta.%s'):format(source, permission))
        VantaCore.Commands.Refresh(source)
    end
end

---Remove permission from player
---@param source any
---@param permission string
function VantaCore.Functions.RemovePermission(source, permission)
    if permission then
        if IsPlayerAceAllowed(source, permission) then
            ExecuteCommand(('remove_principal player.%s vanta.%s'):format(source, permission))
            VantaCore.Commands.Refresh(source)
        end
    else
        for _, v in pairs(VantaCore.Config.Server.Permissions) do
            if IsPlayerAceAllowed(source, v) then
                ExecuteCommand(('remove_principal player.%s vanta.%s'):format(source, v))
                VantaCore.Commands.Refresh(source)
            end
        end
    end
end

-- Checking for Permission Level

---Check if player has permission
---@param source any
---@param permission string
---@return boolean
function VantaCore.Functions.HasPermission(source, permission)
    if type(permission) == 'string' then
        if IsPlayerAceAllowed(source, permission) then return true end
    elseif type(permission) == 'table' then
        for _, permLevel in pairs(permission) do
            if IsPlayerAceAllowed(source, permLevel) then return true end
        end
    end

    return false
end

---Get the players permissions
---@param source any
---@return table
function VantaCore.Functions.GetPermission(source)
    local src = source
    local perms = {}
    for _, v in pairs(VantaCore.Config.Server.Permissions) do
        if IsPlayerAceAllowed(src, v) then
            perms[v] = true
        end
    end
    return perms
end

---Get admin messages opt-in state for player
---@param source any
---@return boolean
function VantaCore.Functions.IsOptin(source)
    local license = VantaCore.Functions.GetIdentifier(source, 'license')
    if not license or not VantaCore.Functions.HasPermission(source, 'admin') then return false end
    local Player = VantaCore.Functions.GetPlayer(source)
    return Player ~= nil and Player.PlayerData.optin -- admins still on character select have no Player yet
end

---Toggle opt-in to admin messages
---@param source any
function VantaCore.Functions.ToggleOptin(source)
    local license = VantaCore.Functions.GetIdentifier(source, 'license')
    if not license or not VantaCore.Functions.HasPermission(source, 'admin') then return end
    local Player = VantaCore.Functions.GetPlayer(source)
    if not Player then return end
    Player.PlayerData.optin = not Player.PlayerData.optin
    Player.Functions.SetPlayerData('optin', Player.PlayerData.optin)
end

---Check if player is banned
---@param source any
---@return boolean, string?
function VantaCore.Functions.IsPlayerBanned(source)
    local plicense = VantaCore.Functions.GetIdentifier(source, 'license')
    local result = MySQL.single.await('SELECT id, reason, expire FROM bans WHERE license = ?', { plicense })
    if not result then return false end
    if os.time() < result.expire then
        local timeTable = os.date('*t', tonumber(result.expire))
        return true, 'You have been banned from the server:\n' .. result.reason .. '\nYour ban expires ' .. timeTable.day .. '/' .. timeTable.month .. '/' .. timeTable.year .. ' ' .. timeTable.hour .. ':' .. timeTable.min .. '\n'
    else
        MySQL.query('DELETE FROM bans WHERE id = ?', { result.id })
    end
    return false
end

-- Retrieves information about the database connection.
--- @return table; A table containing the database information.
function VantaCore.Functions.GetDatabaseInfo()
    local details = {
        exists = false,
        database = '',
    }
    local connectionString = GetConvar('mysql_connection_string', '')

    if connectionString == '' then
        return details
    elseif connectionString:find('mysql://') then
        connectionString = connectionString:sub(9, -1)
        details.database = connectionString:sub(connectionString:find('/') + 1, -1):gsub('[%?]+[%w%p]*$', '')
        details.exists = true
        return details
    else
        connectionString = { string.strsplit(';', connectionString) }

        for i = 1, #connectionString do
            local v = connectionString[i]
            if v:match('database') then
                details.database = v:sub(10, #v)
                details.exists = true
                return details
            end
        end
    end
end

---Check for duplicate license
---@param license any
---@return boolean
function VantaCore.Functions.IsLicenseInUse(license)
    local players = GetPlayers()
    for _, player in pairs(players) do
        local playerLicense = VantaCore.Functions.GetIdentifier(player, 'license')
        if playerLicense == license then return true end
    end
    return false
end

-- Utility functions

---Check if a player has an item [deprecated]
---@param source any
---@param items table|string
---@param amount number
---@return boolean
function VantaCore.Functions.HasItem(source, items, amount)
    if GetResourceState(VantaCore.Config.Integrations.Inventory) == 'missing' then return end
    return exports[VantaCore.Config.Integrations.Inventory]:HasItem(source, items, amount)
end

---Notify
---@param source any
---@param text string
---@param type string
---@param length number
function VantaCore.Functions.Notify(source, text, type, length)
    TriggerClientEvent('Vanta:Notify', source, text, type, length)
end

for functionName, func in pairs(VantaCore.Functions) do
    if type(func) == 'function' then
        exports(functionName, func)
    end
end
