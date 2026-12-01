-- Client vehicle-spawn callbacks, inherited from qb-core.
--
-- Any client can trigger a server callback with any arguments, so these must not let a normal
-- player spawn vehicles. Resources that spawn vehicles for players (garages, job vehicles, shops)
-- should call VantaCore.Functions.SpawnVehicle / CreateVehicle / CreateAutomobile from their own
-- server code after checking job, location, ownership and so on. These callbacks are only for
-- admin tooling, need VantaCore.Config.Server.ClientVehicleSpawnPermission, and can be switched off
-- entirely with `set vanta_client_vehicle_spawn "false"`.

local LOG_INTERVAL = 60 -- seconds between refusal logs for the same player, so a spamming client can't flood the log
local lastRefusalLog = {}

local function isCoords(coords)
    if coords == nil then return true end
    local t = type(coords)
    if t ~= 'vector3' and t ~= 'vector4' and t ~= 'table' then return false end
    return type(coords.x) == 'number' and type(coords.y) == 'number' and type(coords.z) == 'number'
end

local function logRefusal(src, name, model, reason)
    local now = os.time()
    if lastRefusalLog[src] and now - lastRefusalLog[src] < LOG_INTERVAL then return end
    lastRefusalLog[src] = now
    local Player = VantaCore.Functions.GetPlayer(src)
    local citizenid = Player and Player.PlayerData.citizenid or 'none'
    TriggerEvent(VantaCore.Config.Integrations.LogEvent, 'anticheat', 'Anti-Cheat', 'red',
        ('**%s** (CitizenID: %s | ID: %s) was refused vehicle spawn callback **%s** (model: %s, reason: %s)')
        :format(GetPlayerName(src) or 'unknown', citizenid, src, name, tostring(model), reason), false)
end

---Whether `src` may use the client vehicle-spawn callbacks. Logs refusals.
---@param src number
---@param name string callback name, for the log
---@param model any
---@param coords any
---@return boolean
function VantaCore.Functions.CanClientSpawnVehicle(src, name, model, coords)
    local cfg = VantaCore.Config.Server
    if not cfg.ClientVehicleSpawn then
        logRefusal(src, name, model, 'disabled')
        return false
    end
    if not VantaCore.Functions.HasPermission(src, cfg.ClientVehicleSpawnPermission or 'admin') then
        logRefusal(src, name, model, 'no permission')
        return false
    end
    local mt = type(model)
    if not ((mt == 'string' and model ~= '') or mt == 'number') or not isCoords(coords) then
        logRefusal(src, name, model, 'bad arguments')
        return false
    end
    return true
end

AddEventHandler('playerDropped', function()
    lastRefusalLog[source] = nil
end)

-- Use this for player vehicle spawning
-- Vehicle server-side spawning callback (netId)
-- use the netid on the client with the NetworkGetEntityFromNetworkId native
-- convert it to a vehicle via the NetToVeh native
local function spawnVehicle(name)
    return function(source, cb, model, coords, warp)
        if not VantaCore.Functions.CanClientSpawnVehicle(source, name, model, coords) then return cb(nil) end
        local veh = VantaCore.Functions.SpawnVehicle(source, model, coords, warp)
        cb(DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil)
    end
end

-- Use this for long distance vehicle spawning
-- vehicle server-side spawning callback (netId)
-- use the netid on the client with the NetworkGetEntityFromNetworkId native
-- convert it to a vehicle via the NetToVeh native
local function createVehicle(name)
    return function(source, cb, model, coords, warp)
        if not VantaCore.Functions.CanClientSpawnVehicle(source, name, model, coords) then return cb(nil) end
        local veh = VantaCore.Functions.CreateAutomobile(source, model, coords, warp)
        cb(DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil)
    end
end

VantaCore.Functions.CreateCallback('Vanta:Server:SpawnVehicle', spawnVehicle('Vanta:Server:SpawnVehicle'))
VantaCore.Functions.CreateCallback('Vanta:Server:CreateVehicle', createVehicle('Vanta:Server:CreateVehicle'))

-- Old qb-core names, for admin tools that still call them. Same checks.
if VantaCompat and VantaCompat.Enabled then
    VantaCore.Functions.CreateCallback('QBCore:Server:SpawnVehicle', spawnVehicle('QBCore:Server:SpawnVehicle'))
    VantaCore.Functions.CreateCallback('QBCore:Server:CreateVehicle', createVehicle('QBCore:Server:CreateVehicle'))
end
