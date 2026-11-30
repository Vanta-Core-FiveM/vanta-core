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

print(('%d passed, %d failed'):format(passes, failures))
os.exit(failures == 0 and 0 or 1)
