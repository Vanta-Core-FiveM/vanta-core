-- Unit tests for the pure-Lua parts of Vanta Core, run with stock Lua 5.4 and stubbed FiveM APIs.
-- Usage (from the repo root): lua tools/test_core.lua .
local root = assert(arg[1], 'pass the vanta-core folder')
local failures, passes = 0, 0
local function check(name, cond, detail)
    if cond then passes = passes + 1 else failures = failures + 1; print('FAIL ' .. name .. (detail and (': ' .. tostring(detail)) or '')) end
end
local function loadCore(rel) return assert(loadfile(root .. '/' .. rel))() end

-- ── fake FiveM event bus: synchronous, like TriggerEvent ──
local handlers, netEvents = {}, {}
function AddEventHandler(name, fn) handlers[name] = handlers[name] or {}; table.insert(handlers[name], fn) end
function RegisterNetEvent(name, fn) netEvents[name] = true; if fn then AddEventHandler(name, fn) end end
function TriggerEvent(name, ...) for _, fn in ipairs(handlers[name] or {}) do fn(...) end end

VantaCore = { Shared = {}, Config = { Compat = { QBCore = true } } }

-- ── locale: values containing % ──
loadCore('shared/locale.lua')
local lang = Locale:new({ phrases = { pay = 'You got $%{value}', pct = 'Tax is %{rate} today' }, warnOnMissing = false })
check('locale basic', lang:t('pay', { value = 50 }) == 'You got $50', lang:t('pay', { value = 50 }))
local ok, res = pcall(lang.t, lang, 'pct', { rate = '50%' })
check('locale value with %', ok and res == 'Tax is 50% today', res)
ok, res = pcall(lang.t, lang, 'pct', { rate = '%1%2' })
check('locale value with capture-like %1', ok and res == 'Tax is %1%2 today', res)

-- ── RandomStr / RandomInt ──
loadCore('shared/functions.lua')
local s, n = VantaCore.Shared.RandomStr(12), VantaCore.Shared.RandomInt(9)
check('RandomStr length/charset', #s == 12 and s:match('^[A-Za-z]+$') ~= nil, s)
check('RandomInt length/charset', #n == 9 and n:match('^%d+$') ~= nil, n)
check('Random zero/negative length', VantaCore.Shared.RandomStr(0) == '' and VantaCore.Shared.RandomInt(-1) == '')

-- ── compat mirror ──
loadCore('compat/qb/shared.lua')
check('legacy name', VantaCompat.LegacyName('Vanta:Client:OnPlayerLoaded') == 'QBCore:Client:OnPlayerLoaded')
check('legacy override', VantaCompat.LegacyName('Vanta:Client:DrawText') == 'qb-core:client:DrawText')

VantaCompat.MirrorEvents({ 'Vanta:Notify', 'Vanta:Client:OnJobUpdate' }, true)
check('legacy registered as net event on client', netEvents['QBCore:Notify'] and netEvents['qb-core:client:DrawText'] == nil)

local seen = {}
AddEventHandler('Vanta:Notify', function(text) seen[#seen + 1] = 'vanta:' .. text end)
AddEventHandler('QBCore:Notify', function(text) seen[#seen + 1] = 'qb:' .. text end)

seen = {}; TriggerEvent('Vanta:Notify', 'a')
table.sort(seen)
check('vanta -> legacy, each listener once', #seen == 2 and seen[1] == 'qb:a' and seen[2] == 'vanta:a', table.concat(seen, ','))
seen = {}; TriggerEvent('QBCore:Notify', 'b')
check('legacy -> vanta, each listener once', #seen == 2, table.concat(seen, ','))

-- nested: a handler of one mirrored event firing another mirrored event must still be mirrored
local jobSeen = 0
AddEventHandler('QBCore:Client:OnJobUpdate', function() jobSeen = jobSeen + 1 end)
AddEventHandler('Vanta:Notify', function(text) if text == 'nested' then TriggerEvent('Vanta:Client:OnJobUpdate', {}) end end)
TriggerEvent('Vanta:Notify', 'nested')
check('nested different event is mirrored', jobSeen == 1, jobSeen)

-- arguments, including nil holes, pass through
local got
AddEventHandler('QBCore:Client:OnJobUpdate', function(a, b, c) got = { a, b, c } end)
TriggerEvent('Vanta:Client:OnJobUpdate', 1, nil, 3)
check('args with nil pass through', got and got[1] == 1 and got[2] == nil and got[3] == 3)

-- disabled compat: no mirroring at all
handlers = {}
VantaCore.Config.Compat.QBCore = false
loadCore('compat/qb/shared.lua')
VantaCompat.MirrorEvents({ 'Vanta:Notify' }, true)
local legacyHit = false
AddEventHandler('QBCore:Notify', function() legacyHit = true end)
TriggerEvent('Vanta:Notify', 'x')
check('compat off: no mirror', not legacyHit)

-- ── database setup (server/database.lua) with a fake MySQL ──
local function readFile(rel)
    local f = assert(io.open(root .. '/' .. rel, 'rb')); local s = f:read('a'); f:close(); return s
end
local db -- fake database state for one scenario
function GetCurrentResourceName() return 'vanta-core' end
function LoadResourceFile(_, file) local ok, s = pcall(readFile, file); return ok and s or nil end
function CreateThread(fn) fn() end
promise = { new = function() return { resolve = function() end } end }
Citizen = { Await = function() end }
exports = function() end
local realPrint = print
MySQL = {
    ready = function(cb) cb() end,
    query = { await = function(sql)
        db.executed[#db.executed + 1] = sql
        if db.failOn and sql:find(db.failOn, 1, true) then error('simulated SQL error') end
        return {}
    end },
    scalar = { await = function() return db.hasIndexColumns and 1 or 0 end },
}
local function runSetup(state)
    db = state; db.executed = {}
    print = function() end
    loadCore('server/database.lua')
    print = realPrint
    return db.executed
end
local function countMatching(list, pattern)
    local n = 0
    for _, s in ipairs(list) do if s:match(pattern) then n = n + 1 end end
    return n
end

VantaCore.Config.Database = { AutoSetup = true }
local ran = runSetup({ hasIndexColumns = false })
check('setup creates the 3 tables', countMatching(ran, '^CREATE TABLE IF NOT EXISTS') == 3, #ran)
check('setup migrates an old database', countMatching(ran, '^ALTER TABLE `players`') == 1)
ran = runSetup({ hasIndexColumns = true })
check('setup skips an applied migration', countMatching(ran, '^ALTER TABLE') == 0 and #ran == 3, #ran)
ran = runSetup({ hasIndexColumns = false, failOn = 'CREATE TABLE IF NOT EXISTS `bans`' })
check('setup stops after a failed table', countMatching(ran, '^ALTER') == 0 and countMatching(ran, 'player_contacts') == 0)
VantaCore.Config.Database.AutoSetup = false
check('AutoSetup off runs nothing', #runSetup({ hasIndexColumns = false }) == 0)
VantaCore.Config.Database.AutoSetup = true

-- statement splitting: separators inside strings, identifiers and comments must not split
local split = VantaDatabase.SplitStatements([[
INSERT INTO t VALUES ('a;b', "c;d", `e;f`, 'it''s;', 'back\'slash;'); -- trailing; comment
# hash; comment
SELECT 1; /* block; comment */ SELECT 2;
-- only a comment;
]])
check('split count', #split == 3, #split)
check('split keeps quoted ;', split[1] == [[INSERT INTO t VALUES ('a;b', "c;d", `e;f`, 'it''s;', 'back\'slash;')]], split[1])
check('split drops comments', split[2] == 'SELECT 1' and split[3] == 'SELECT 2', tostring(split[2]) .. '|' .. tostring(split[3]))
check('vanta.sql splits into 3', #VantaDatabase.SplitStatements(readFile('vanta.sql')) == 3)
check('migration 001 is one statement', #VantaDatabase.SplitStatements(readFile('sql/migrations/001_unique_id_indexes.sql')) == 1)

-- ── client vehicle-spawn callbacks (server/vehicles.lua) ──
local admins, spawned, logs = { [1] = true }, {}, {}
VantaCore.Functions = VantaCore.Functions or {}
VantaCore.ServerCallbacks = {}
VantaCore.Config.Server = { ClientVehicleSpawn = true, ClientVehicleSpawnPermission = 'admin' }
VantaCore.Config.Integrations = { LogEvent = 'test:log' }
function VantaCore.Functions.CreateCallback(name, cb) VantaCore.ServerCallbacks[name] = cb end
function VantaCore.Functions.HasPermission(src, perm) return perm == 'admin' and admins[src] == true end
function VantaCore.Functions.GetPlayer(src) return { PlayerData = { citizenid = 'CID' .. src } } end
function VantaCore.Functions.SpawnVehicle(src, model) spawned[#spawned + 1] = 'spawn:' .. src .. ':' .. tostring(model); return 100 end
function VantaCore.Functions.CreateAutomobile(src, model) spawned[#spawned + 1] = 'auto:' .. src .. ':' .. tostring(model); return 101 end
function DoesEntityExist(e) return e ~= nil end
function NetworkGetNetworkIdFromEntity(e) return e + 1000 end
function GetPlayerName(src) return 'player' .. src end
AddEventHandler('test:log', function(category) logs[#logs + 1] = category end)

local function callVehicle(name, src, ...)
    local result, answered = nil, false
    VantaCore.ServerCallbacks[name](src, function(v) answered = true; result = v end, ...)
    return answered, result
end

VantaCompat.Enabled = true
loadCore('server/vehicles.lua')
local coords = { x = 1.0, y = 2.0, z = 3.0 }
local answered, netId = callVehicle('Vanta:Server:SpawnVehicle', 2, 'rhino', coords)
check('player refused SpawnVehicle', answered and netId == nil and #spawned == 0, #spawned)
answered, netId = callVehicle('Vanta:Server:CreateVehicle', 2, 'lazer', coords)
check('player refused CreateVehicle', answered and netId == nil and #spawned == 0, #spawned)
answered, netId = callVehicle('QBCore:Server:SpawnVehicle', 2, 'rhino', coords)
check('player refused legacy SpawnVehicle', answered and netId == nil and #spawned == 0, #spawned)
check('refusal logged once per interval', #logs == 1 and logs[1] == 'anticheat', #logs)

answered, netId = callVehicle('Vanta:Server:SpawnVehicle', 1, 'adder', coords, true)
check('admin can SpawnVehicle', netId == 1100 and spawned[1] == 'spawn:1:adder', tostring(netId))
answered, netId = callVehicle('Vanta:Server:CreateVehicle', 1, 'adder')
check('admin can CreateVehicle without coords', netId == 1101 and spawned[2] == 'auto:1:adder', tostring(netId))
answered, netId = callVehicle('QBCore:Server:CreateVehicle', 1, 'adder', coords)
check('admin can use legacy name', netId == 1101 and #spawned == 3, tostring(netId))

local before = #spawned
answered, netId = callVehicle('Vanta:Server:SpawnVehicle', 1, { 'x' }, coords)
check('admin bad model refused', answered and netId == nil and #spawned == before)
answered, netId = callVehicle('Vanta:Server:SpawnVehicle', 1, 'adder', { x = 'a' })
check('admin bad coords refused', answered and netId == nil and #spawned == before)

VantaCore.Config.Server.ClientVehicleSpawn = false
answered, netId = callVehicle('Vanta:Server:SpawnVehicle', 1, 'adder', coords)
check('switch off refuses admins too', answered and netId == nil and #spawned == before)
VantaCore.Config.Server.ClientVehicleSpawn = true

VantaCore.ServerCallbacks = {}
VantaCompat.Enabled = false
loadCore('server/vehicles.lua')
check('compat off: no legacy vehicle callbacks', VantaCore.ServerCallbacks['QBCore:Server:SpawnVehicle'] == nil
    and VantaCore.ServerCallbacks['Vanta:Server:SpawnVehicle'] ~= nil)

print(('%d passed, %d failed'):format(passes, failures))
os.exit(failures == 0 and 0 or 1)
