VantaCore.Players            = {}
VantaCore.Player             = {}
VantaCore.PlayersByCitizenId = {}
local resourceName        = GetCurrentResourceName()

-- ─────────────────────────── Player class ───────────────────────────────────

local varargMethods       = {
    'GetPlayerData', 'UpdateClient', 'SetJob', 'SetGang', 'Notify', 'HasItem',
    'SetJobDuty', 'SetPlayerData', 'SetMetaData', 'GetMetaData',
    'AddRep', 'RemoveRep', 'GetRep', 'AddMoney', 'RemoveMoney', 'SetMoney', 'GetMoney',
    'AddMethod', 'AddField',
}
local noargMethods        = { 'GetName', 'Save', 'Logout' }

local function isCallable(value)
    if type(value) == 'function' then return true end
    if type(value) == 'table' and type(rawget(value, '__cfx_functionReference')) == 'string' then return true end
    local mt = getmetatable(value)
    return mt and type(mt.__call) == 'function'
end

local function buildMethodTable(player)
    local t = {}
    for _, name in ipairs(varargMethods) do
        local fn = player[name]
        t[name] = function(...) return fn(player, ...) end
    end
    for _, name in ipairs(noargMethods) do
        local fn = player[name]
        t[name] = function() return fn(player) end
    end
    return t
end

local Player   = {}
Player.__index = Player

function Player.new(PlayerData, Offline)
    local self                      = setmetatable({}, Player)
    self.PlayerData                 = PlayerData
    self.Offline                    = Offline or false
    self.Functions                  = buildMethodTable(self)
    self.Functions.UpdatePlayerData = self.Functions.UpdateClient
    return self
end

-- ─────────────────────────── instance methods ───────────────────────────────

function Player:GetPlayerData()
    return self.PlayerData
end

function Player:UpdateClient(key, val)
    if self.Offline then return end
    if key then
        TriggerEvent('Vanta:Server:OnPlayerUpdated', self.PlayerData.source, key, val)
        TriggerClientEvent('Vanta:Client:OnPlayerUpdated', self.PlayerData.source, key, val)
    else
        TriggerEvent('Vanta:Player:SetPlayerData', self.PlayerData)
        TriggerEvent('Vanta:Server:OnPlayerUpdated', self.PlayerData.source, 'all', self.PlayerData)
        TriggerClientEvent('Vanta:Client:OnPlayerUpdated', self.PlayerData.source, 'all', self.PlayerData)
    end
end

function Player:SetJob(job, grade)
    job   = job:lower()
    grade = grade or '0'
    if not VantaCore.Shared.Jobs[job] then return false end
    self.PlayerData.job = {
        name   = job,
        label  = VantaCore.Shared.Jobs[job].label,
        onduty = VantaCore.Shared.Jobs[job].defaultDuty,
        type   = VantaCore.Shared.Jobs[job].type or 'none',
        grade  = {
            name    = 'No Grades',
            level   = 0,
            payment = 30,
            isboss  = false,
        }
    }
    local gradeKey      = tostring(grade)
    local jobGradeInfo  = VantaCore.Shared.Jobs[job].grades[gradeKey]
    if jobGradeInfo then
        self.PlayerData.job.grade.name    = jobGradeInfo.name
        self.PlayerData.job.grade.level   = tonumber(gradeKey)
        self.PlayerData.job.grade.payment = jobGradeInfo.payment
        self.PlayerData.job.grade.isboss  = jobGradeInfo.isboss or false
        self.PlayerData.job.isboss        = jobGradeInfo.isboss or false
    end
    if not self.Offline then
        self:UpdateClient('job', self.PlayerData.job)
    end
    return true
end

function Player:SetGang(gang, grade)
    gang  = gang:lower()
    grade = grade or '0'
    if not VantaCore.Shared.Gangs[gang] then return false end
    self.PlayerData.gang = {
        name  = gang,
        label = VantaCore.Shared.Gangs[gang].label,
        grade = {
            name   = 'No Grades',
            level  = 0,
            isboss = false,
        }
    }
    local gradeKey       = tostring(grade)
    local gangGradeInfo  = VantaCore.Shared.Gangs[gang].grades[gradeKey]
    if gangGradeInfo then
        self.PlayerData.gang.grade.name   = gangGradeInfo.name
        self.PlayerData.gang.grade.level  = tonumber(gradeKey)
        self.PlayerData.gang.grade.isboss = gangGradeInfo.isboss or false
        self.PlayerData.gang.isboss       = gangGradeInfo.isboss or false
    end
    if not self.Offline then
        self:UpdateClient('gang', self.PlayerData.gang)
    end
    return true
end

function Player:Notify(text, notifyType, length)
    TriggerClientEvent('Vanta:Notify', self.PlayerData.source, text, notifyType, length)
end

function Player:HasItem(items, amount)
    return VantaCore.Functions.HasItem(self.PlayerData.source, items, amount)
end

function Player:GetName()
    local charinfo = self.PlayerData.charinfo
    return charinfo.firstname .. ' ' .. charinfo.lastname
end

function Player:SetJobDuty(onDuty)
    self.PlayerData.job.onduty = not not onDuty
    if not self.Offline then
        self:UpdateClient('job', self.PlayerData.job)
    end
end

function Player:SetPlayerData(key, val)
    if not key or type(key) ~= 'string' then return end
    self.PlayerData[key] = val
    self:UpdateClient(key, val)
end

function Player:SetMetaData(meta, val)
    if not meta or type(meta) ~= 'string' then return end
    if meta == 'hunger' or meta == 'thirst' then
        val = math.min(100, math.max(0, val))
    end
    self.PlayerData.metadata[meta] = val
    self:UpdateClient('metadata', self.PlayerData.metadata)
end

function Player:GetMetaData(meta)
    if not meta or type(meta) ~= 'string' then return end
    return self.PlayerData.metadata[meta]
end

function Player:AddRep(rep, amount)
    if not rep or not amount then return end
    local addAmount                      = tonumber(amount)
    local currentRep                     = self.PlayerData.metadata['rep'][rep] or 0
    self.PlayerData.metadata['rep'][rep] = currentRep + addAmount
    self:UpdateClient('metadata', self.PlayerData.metadata)
end

function Player:RemoveRep(rep, amount)
    if not rep or not amount then return end
    local removeAmount                   = tonumber(amount)
    local currentRep                     = self.PlayerData.metadata['rep'][rep] or 0
    self.PlayerData.metadata['rep'][rep] = math.max(0, currentRep - removeAmount)
    self:UpdateClient('metadata', self.PlayerData.metadata)
end

function Player:GetRep(rep)
    if not rep then return end
    return self.PlayerData.metadata['rep'][rep] or 0
end

function Player:AddMoney(moneytype, amount, reason)
    reason    = reason or 'unknown'
    moneytype = moneytype:lower()
    amount    = tonumber(amount)
    if not amount or amount < 0 then return end
    if not self.PlayerData.money[moneytype] then return false end
    self.PlayerData.money[moneytype] = self.PlayerData.money[moneytype] + amount
    if not self.Offline then
        self:UpdateClient('money', self.PlayerData.money)
        local logExtra = amount > 100000
        TriggerEvent(VantaCore.Config.Integrations.LogEvent, 'playermoney', 'AddMoney', 'lightgreen',
            '**' .. self.PlayerData.name ..
            ' (citizenid: ' .. self.PlayerData.citizenid ..
            ' | id: ' .. self.PlayerData.source .. ')** $' .. amount ..
            ' (' .. moneytype .. ') added, new ' .. moneytype ..
            ' balance: ' .. self.PlayerData.money[moneytype] ..
            ' reason: ' .. reason, logExtra)
        TriggerClientEvent('hud:client:OnMoneyChange', self.PlayerData.source, moneytype, amount, false)
        TriggerClientEvent('Vanta:Client:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'add', reason)
        TriggerEvent('Vanta:Server:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'add', reason)
    end
    return true
end

function Player:RemoveMoney(moneytype, amount, reason)
    reason    = reason or 'unknown'
    moneytype = moneytype:lower()
    amount    = tonumber(amount)
    if not amount or amount < 0 then return end
    if not self.PlayerData.money[moneytype] then return false end
    for _, mtype in pairs(VantaCore.Config.Money.DontAllowMinus) do
        if mtype == moneytype and (self.PlayerData.money[moneytype] - amount) < 0 then
            return false
        end
    end
    if self.PlayerData.money[moneytype] - amount < VantaCore.Config.Money.MinusLimit then return false end
    self.PlayerData.money[moneytype] = self.PlayerData.money[moneytype] - amount
    if not self.Offline then
        self:UpdateClient('money', self.PlayerData.money)
        local logExtra = amount > 100000
        TriggerEvent(VantaCore.Config.Integrations.LogEvent, 'playermoney', 'RemoveMoney', 'red',
            '**' .. self.PlayerData.name ..
            ' (citizenid: ' .. self.PlayerData.citizenid ..
            ' | id: ' .. self.PlayerData.source .. ')** $' .. amount ..
            ' (' .. moneytype .. ') removed, new ' .. moneytype ..
            ' balance: ' .. self.PlayerData.money[moneytype] ..
            ' reason: ' .. reason, logExtra)
        TriggerClientEvent('hud:client:OnMoneyChange', self.PlayerData.source, moneytype, amount, true)
        if moneytype == 'bank' then
            TriggerClientEvent(VantaCore.Config.Integrations.PhoneRemoveBankEvent, self.PlayerData.source, amount)
        end
        TriggerClientEvent('Vanta:Client:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'remove', reason)
        TriggerEvent('Vanta:Server:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'remove', reason)
    end
    return true
end

function Player:SetMoney(moneytype, amount, reason)
    reason    = reason or 'unknown'
    moneytype = moneytype:lower()
    amount    = tonumber(amount)
    if not amount or amount < 0 then return false end
    if not self.PlayerData.money[moneytype] then return false end
    local difference = amount - self.PlayerData.money[moneytype]
    self.PlayerData.money[moneytype] = amount
    if not self.Offline then
        self:UpdateClient('money', self.PlayerData.money)
        TriggerEvent(VantaCore.Config.Integrations.LogEvent, 'playermoney', 'SetMoney', 'green',
            '**' .. self.PlayerData.name ..
            ' (citizenid: ' .. self.PlayerData.citizenid ..
            ' | id: ' .. self.PlayerData.source .. ')** $' .. amount ..
            ' (' .. moneytype .. ') set, new ' .. moneytype ..
            ' balance: ' .. self.PlayerData.money[moneytype] ..
            ' reason: ' .. reason)
        TriggerClientEvent('hud:client:OnMoneyChange', self.PlayerData.source, moneytype, math.abs(difference), difference < 0)
        TriggerClientEvent('Vanta:Client:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'set', reason)
        TriggerEvent('Vanta:Server:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'set', reason)
    end
    return true
end

function Player:GetMoney(moneytype)
    if not moneytype then return false end
    return self.PlayerData.money[moneytype:lower()]
end

function Player:Save()
    if self.Offline then
        VantaCore.Player.SaveOffline(self.PlayerData)
    else
        VantaCore.Player.Save(self.PlayerData.source)
    end
end

function Player:Logout()
    if self.Offline then return end
    VantaCore.Player.Logout(self.PlayerData.source)
end

function Player:AddMethod(methodName, handler)
    if type(methodName) ~= 'string' or not isCallable(handler) then return false end
    self[methodName]           = handler
    self.Functions[methodName] = handler
    return true
end

function Player:AddField(fieldName, data)
    if type(fieldName) ~= 'string' or isCallable(data) then return false end
    self[fieldName] = data
    return true
end

-- ─────────────────────────── module-private helpers ─────────────────────────

local function decodePlayerFields(PlayerData)
    PlayerData.money    = json.decode(PlayerData.money)
    PlayerData.job      = json.decode(PlayerData.job)
    PlayerData.gang     = json.decode(PlayerData.gang)
    PlayerData.position = json.decode(PlayerData.position)
    PlayerData.metadata = json.decode(PlayerData.metadata)
    PlayerData.charinfo = json.decode(PlayerData.charinfo)
    -- SELECT * also returns the indexed lookup columns from the unique-id migration; they only
    -- duplicate values above, so keep them out of PlayerData (and off the network).
    for key in pairs(PlayerData) do
        if type(key) == 'string' and key:sub(1, 6) == 'vanta_' then
            PlayerData[key] = nil
        end
    end
end

local function applyDefaults(playerData, defaults)
    for key, value in pairs(defaults) do
        if type(value) == 'function' then
            playerData[key] = playerData[key] or value()
        elseif type(value) == 'table' then
            playerData[key] = playerData[key] or {}
            applyDefaults(playerData[key], value)
        else
            playerData[key] = playerData[key] or value
        end
    end
end

-- ─────────────────────────── login / logout ─────────────────────────────────

function VantaCore.Player.Login(source, citizenid, newData)
    if source and source ~= '' then
        if citizenid then
            local license    = VantaCore.Functions.GetIdentifier(source, 'license')
            local PlayerData = MySQL.prepare.await('SELECT * FROM players where citizenid = ?', { citizenid })
            if PlayerData and license == PlayerData.license then
                decodePlayerFields(PlayerData)
                VantaCore.Player.CheckPlayerData(source, PlayerData)
            else
                DropPlayer(source, Lang:t('info.exploit_dropped'))
                TriggerEvent(VantaCore.Config.Integrations.LogEvent, 'anticheat', 'Anti-Cheat', 'white', GetPlayerName(source) .. ' Has Been Dropped For Character Joining Exploit', false)
                return false
            end
        else
            VantaCore.Player.CheckPlayerData(source, newData)
        end
        return true
    else
        VantaCore.ShowError(resourceName, 'ERROR VANTACORE.PLAYER.LOGIN - NO SOURCE GIVEN!')
        return false
    end
end

function VantaCore.Player.Logout(source)
    local player = VantaCore.Players[source]
    if not player then return end
    player.Functions.Save()
    TriggerClientEvent('Vanta:Client:OnPlayerUnload', source)
    TriggerEvent('Vanta:Server:OnPlayerUnload', source)
    VantaCore.PlayersByCitizenId[player.PlayerData.citizenid] = nil
    VantaCore.Players[source] = nil
end

-- ─────────────────────────── offline player lookups ─────────────────────────

function VantaCore.Player.GetOfflinePlayer(citizenid)
    if not citizenid then return nil end
    local PlayerData = MySQL.prepare.await('SELECT * FROM players where citizenid = ?', { citizenid })
    if PlayerData then
        decodePlayerFields(PlayerData)
        return VantaCore.Player.CheckPlayerData(nil, PlayerData)
    end
    return nil
end

function VantaCore.Player.GetPlayerByLicense(license)
    if not license then return nil end
    local source = VantaCore.Functions.GetSource(license)
    if source > 0 then
        return VantaCore.Players[source]
    else
        return VantaCore.Player.GetOfflinePlayerByLicense(license)
    end
end

function VantaCore.Player.GetOfflinePlayerByLicense(license)
    if not license then return nil end
    local PlayerData = MySQL.prepare.await('SELECT * FROM players where license = ?', { license })
    if PlayerData then
        decodePlayerFields(PlayerData)
        return VantaCore.Player.CheckPlayerData(nil, PlayerData)
    end
    return nil
end

-- ─────────────────────────── data validation / construction ─────────────────

function VantaCore.Player.CheckPlayerData(source, PlayerData)
    PlayerData    = PlayerData or {}
    local Offline = not source

    if source then
        PlayerData.source  = source
        PlayerData.license = PlayerData.license or VantaCore.Functions.GetIdentifier(source, 'license')
        PlayerData.name    = GetPlayerName(source)
    end

    local validatedJob = false
    if PlayerData.job and PlayerData.job.name ~= nil and PlayerData.job.grade and PlayerData.job.grade.level ~= nil then
        local jobInfo = VantaCore.Shared.Jobs[PlayerData.job.name]
        if jobInfo then
            local jobGradeInfo = jobInfo.grades[tostring(PlayerData.job.grade.level)]
            if jobGradeInfo then
                PlayerData.job.label         = jobInfo.label
                PlayerData.job.grade.name    = jobGradeInfo.name
                PlayerData.job.grade.payment = jobGradeInfo.payment
                PlayerData.job.grade.isboss  = jobGradeInfo.isboss or false
                PlayerData.job.isboss        = jobGradeInfo.isboss or false
                validatedJob                 = true
            end
        end
    end

    if not validatedJob then PlayerData.job = nil end

    local validatedGang = false
    if PlayerData.gang and PlayerData.gang.name ~= nil and PlayerData.gang.grade and PlayerData.gang.grade.level ~= nil then
        local gangInfo = VantaCore.Shared.Gangs[PlayerData.gang.name]
        if gangInfo then
            local gangGradeInfo = gangInfo.grades[tostring(PlayerData.gang.grade.level)]
            if gangGradeInfo then
                PlayerData.gang.label         = gangInfo.label
                PlayerData.gang.grade.name    = gangGradeInfo.name
                PlayerData.gang.grade.payment = gangGradeInfo.payment
                PlayerData.gang.grade.isboss  = gangGradeInfo.isboss or false
                PlayerData.gang.isboss        = gangGradeInfo.isboss or false
                validatedGang                 = true
            end
        end
    end

    if not validatedGang then PlayerData.gang = nil end

    applyDefaults(PlayerData, VantaCore.Config.Player.PlayerDefaults)

    if PlayerData.job and VantaCore.Shared.ForceJobDefaultDutyAtLogin then
        local jobInfo = VantaCore.Shared.Jobs[PlayerData.job.name]
        if jobInfo then
            PlayerData.job.onduty = jobInfo.defaultDuty
        end
    end

    if not Offline and GetResourceState(VantaCore.Config.Integrations.Inventory) ~= 'missing' then
        PlayerData.items = exports[VantaCore.Config.Integrations.Inventory]:LoadInventory(PlayerData.source, PlayerData.citizenid)
    end

    return VantaCore.Player.CreatePlayer(PlayerData, Offline)
end

function VantaCore.Player.CreatePlayer(PlayerData, Offline)
    local player = Player.new(PlayerData, Offline)
    if Offline then return player end
    VantaCore.Players[PlayerData.source]               = player
    VantaCore.PlayersByCitizenId[PlayerData.citizenid] = player
    VantaCore.Player.Save(PlayerData.source)
    TriggerEvent('Vanta:Server:PlayerLoaded', player)
    player:UpdateClient()
    return player
end

-- ─────────────────────────── runtime extension API ──────────────────────────

local function forEachPlayer(ids, fn)
    local idType = type(ids)
    if idType == 'number' then
        if ids == -1 then
            for _, v in pairs(VantaCore.Players) do fn(v) end
        elseif VantaCore.Players[ids] then
            fn(VantaCore.Players[ids])
        end
    elseif idType == 'table' and table.type(ids) == 'array' then
        for i = 1, #ids do forEachPlayer(ids[i], fn) end
    end
end

function VantaCore.Functions.AddPlayerMethod(ids, methodName, handler)
    forEachPlayer(ids, function(v) v:AddMethod(methodName, handler) end)
end

function VantaCore.Functions.AddPlayerField(ids, fieldName, data)
    forEachPlayer(ids, function(v) v:AddField(fieldName, data) end)
end

-- ─────────────────────────── save / persistence ─────────────────────────────

-- Where to save the player. Uses the live position and heading once they have spawned. Before that
-- (still on character/spawn select) or once their ped is gone (disconnecting), the live position is
-- the hidden select room or 0,0,0, so the last saved position is kept instead.
local function getSavePosition(player, source)
    local ped = GetPlayerPed(source)
    if player.spawned and ped ~= 0 and DoesEntityExist(ped) then
        local coords = GetEntityCoords(ped)
        return vector4(coords.x, coords.y, coords.z, GetEntityHeading(ped))
    end
    return player.PlayerData.position
end

function VantaCore.Player.Save(source)
    local player     = VantaCore.Players[source]
    local PlayerData = player and player.PlayerData
    if PlayerData then
        local pcoords = getSavePosition(player, source)
        MySQL.insert('INSERT INTO players (citizenid, cid, license, name, money, charinfo, job, gang, position, metadata) VALUES (:citizenid, :cid, :license, :name, :money, :charinfo, :job, :gang, :position, :metadata) ON DUPLICATE KEY UPDATE cid = :cid, name = :name, money = :money, charinfo = :charinfo, job = :job, gang = :gang, position = :position, metadata = :metadata', {
            citizenid = PlayerData.citizenid,
            cid       = tonumber(PlayerData.cid),
            license   = PlayerData.license,
            name      = PlayerData.name,
            money     = json.encode(PlayerData.money),
            charinfo  = json.encode(PlayerData.charinfo),
            job       = json.encode(PlayerData.job),
            gang      = json.encode(PlayerData.gang),
            position  = json.encode(pcoords),
            metadata  = json.encode(PlayerData.metadata)
        })
        if GetResourceState(VantaCore.Config.Integrations.Inventory) ~= 'missing' then exports[VantaCore.Config.Integrations.Inventory]:SaveInventory(source) end
        if VantaCore.Config.Debug then VantaCore.ShowSuccess(resourceName, PlayerData.name .. ' PLAYER SAVED!') end
    else
        VantaCore.ShowError(resourceName, 'ERROR VANTACORE.PLAYER.SAVE - PLAYERDATA IS EMPTY!')
    end
end

function VantaCore.Player.SaveOffline(PlayerData)
    if PlayerData then
        MySQL.insert('INSERT INTO players (citizenid, cid, license, name, money, charinfo, job, gang, position, metadata) VALUES (:citizenid, :cid, :license, :name, :money, :charinfo, :job, :gang, :position, :metadata) ON DUPLICATE KEY UPDATE cid = :cid, name = :name, money = :money, charinfo = :charinfo, job = :job, gang = :gang, position = :position, metadata = :metadata', {
            citizenid = PlayerData.citizenid,
            cid       = tonumber(PlayerData.cid),
            license   = PlayerData.license,
            name      = PlayerData.name,
            money     = json.encode(PlayerData.money),
            charinfo  = json.encode(PlayerData.charinfo),
            job       = json.encode(PlayerData.job),
            gang      = json.encode(PlayerData.gang),
            position  = json.encode(PlayerData.position),
            metadata  = json.encode(PlayerData.metadata)
        })
        if GetResourceState(VantaCore.Config.Integrations.Inventory) ~= 'missing' then exports[VantaCore.Config.Integrations.Inventory]:SaveInventory(PlayerData, true) end
        if VantaCore.Config.Debug then VantaCore.ShowSuccess(resourceName, PlayerData.name .. ' OFFLINE PLAYER SAVED!') end
    else
        VantaCore.ShowError(resourceName, 'ERROR VANTACORE.PLAYER.SAVEOFFLINE - PLAYERDATA IS EMPTY!')
    end
end

-- ─────────────────────────── character deletion ─────────────────────────────

-- Tables that hold a character's data, keyed by citizenid. Most belong to optional resources.
local playertables = {
    'players', 'apartments', 'bank_accounts', 'crypto_transactions', 'phone_invoices', 'phone_messages',
    'playerskins', 'player_contacts', 'player_houses', 'player_mails', 'player_outfits', 'player_vehicles',
}

-- One DELETE per table that exists in this database. Deleting from a missing table used to fail the
-- whole transaction, so on a server without (say) the phone or housing resources nothing was deleted.
local function deleteCharacterQueries(citizenid)
    local placeholders = ('?,'):rep(#playertables):sub(1, -2)
    local rows = MySQL.query.await(('SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME IN (%s)'):format(placeholders), playertables) or {}
    local exists = {}
    for i = 1, #rows do exists[rows[i].TABLE_NAME] = true end

    local queries = {}
    for i = 1, #playertables do
        local name = playertables[i]
        if exists[name] then
            queries[#queries + 1] = { query = ('DELETE FROM `%s` WHERE citizenid = ?'):format(name), values = { citizenid } }
        end
    end
    return queries
end

function VantaCore.Player.DeleteCharacter(source, citizenid)
    local license = VantaCore.Functions.GetIdentifier(source, 'license')
    local result  = MySQL.scalar.await('SELECT license FROM players where citizenid = ?', { citizenid })
    if license == result then
        MySQL.transaction(deleteCharacterQueries(citizenid), function(result2)
            if result2 then
                TriggerEvent(VantaCore.Config.Integrations.LogEvent, 'joinleave', 'Character Deleted', 'red',
                    '**' .. GetPlayerName(source) .. '** ' .. license .. ' deleted **' .. citizenid .. '**..')
            end
        end)
    else
        DropPlayer(source, Lang:t('info.exploit_dropped'))
        TriggerEvent(VantaCore.Config.Integrations.LogEvent, 'anticheat', 'Anti-Cheat', 'white', GetPlayerName(source) .. ' Has Been Dropped For Character Deletion Exploit', true)
    end
end

function VantaCore.Player.ForceDeleteCharacter(citizenid)
    local result = MySQL.scalar.await('SELECT license FROM players where citizenid = ?', { citizenid })
    if not result then return end
    local existing = VantaCore.Functions.GetPlayerByCitizenId(citizenid)
    if existing then
        local src = existing.PlayerData.source
        -- clear refs to prevent playerDropped from saving
        VantaCore.Players[src] = nil
        VantaCore.PlayersByCitizenId[citizenid] = nil
        DropPlayer(src, 'An admin deleted the character which you are currently using')
    end
    MySQL.transaction(deleteCharacterQueries(citizenid), function(result2)
        if result2 then
            TriggerEvent(VantaCore.Config.Integrations.LogEvent, 'joinleave', 'Character Force Deleted', 'red',
                'Character **' .. citizenid .. '** got deleted')
        end
    end)
end

-- ─────────────────────────── unique ID generators ───────────────────────────

-- Each id below must be unique across every character. Checking that by pulling the value out of the
-- JSON columns makes MySQL read the whole players table, for every check. vanta.sql (and, for older
-- databases, migration 001 which database setup applies automatically) adds indexed generated columns for
-- these values; once they exist they are used instead, and each check becomes a single index lookup.
local uniqueIdColumns = {
    phone       = { column = 'vanta_phone',       json = [[JSON_UNQUOTE(JSON_EXTRACT(charinfo, '$.phone'))]] },
    account     = { column = 'vanta_account',     json = [[JSON_UNQUOTE(JSON_EXTRACT(charinfo, '$.account'))]] },
    fingerprint = { column = 'vanta_fingerprint', json = [[JSON_UNQUOTE(JSON_EXTRACT(metadata, '$.fingerprint'))]] },
    walletid    = { column = 'vanta_walletid',    json = [[JSON_UNQUOTE(JSON_EXTRACT(metadata, '$.walletid'))]] },
    serial      = { column = 'vanta_serial',      json = [[JSON_UNQUOTE(JSON_EXTRACT(metadata, '$.phonedata.SerialNumber'))]] },
}
local indexedColumns = {} -- column name -> true, filled in once the database is ready

local function detectIndexedColumns()
    VantaDatabase.AwaitReady() -- after setup, which may have just added the columns
    local rows = MySQL.query.await([[SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'players' AND COLUMN_NAME LIKE 'vanta\_%']]) or {}
    for i = 1, #rows do
        indexedColumns[rows[i].COLUMN_NAME] = true
    end
    for _, id in pairs(uniqueIdColumns) do
        if not indexedColumns[id.column] then
            print('^3[vanta-core] Unique-id indexes are missing, so character creation scans the players table. Enable VantaCore.Config.Database.AutoSetup or run sql/migrations/001_unique_id_indexes.sql.^0')
            return
        end
    end
end

CreateThread(detectIndexedColumns)

local function existsQuery(idType)
    local id = uniqueIdColumns[idType]
    local where = indexedColumns[id.column] and id.column or id.json
    return ('SELECT EXISTS(SELECT 1 FROM players WHERE %s = ?) AS uniqueCheck'):format(where)
end

local function createUniqueId(generator, query)
    for _ = 1, 100 do
        local value = generator()
        -- compare as text: a number here would make MySQL convert every row's value and skip the index
        if MySQL.prepare.await(query, { tostring(value) }) == 0 then
            return value
        end
    end
    VantaCore.ShowError(resourceName, 'createUniqueId: no unique value after 100 tries')
    return nil
end

function VantaCore.Player.CreateCitizenId()
    return createUniqueId(
        function() return tostring(VantaCore.Shared.RandomStr(3) .. VantaCore.Shared.RandomInt(5)):upper() end,
        'SELECT EXISTS(SELECT 1 FROM players WHERE citizenid = ?) AS uniqueCheck'
    )
end

function VantaCore.Functions.CreateAccountNumber()
    return createUniqueId(
        function() return 'US0' .. math.random(1, 9) .. 'Vanta' .. math.random(1111, 9999) .. math.random(1111, 9999) .. math.random(11, 99) end,
        existsQuery('account')
    )
end

function VantaCore.Functions.CreatePhoneNumber()
    return createUniqueId(
        function() return math.random(100, 999) .. math.random(1000000, 9999999) end,
        existsQuery('phone')
    )
end

function VantaCore.Player.CreateFingerId()
    return createUniqueId(
        function() return tostring(VantaCore.Shared.RandomStr(2) .. VantaCore.Shared.RandomInt(3) .. VantaCore.Shared.RandomStr(1) .. VantaCore.Shared.RandomInt(2) .. VantaCore.Shared.RandomStr(3) .. VantaCore.Shared.RandomInt(4)) end,
        existsQuery('fingerprint')
    )
end

function VantaCore.Player.CreateWalletId()
    return createUniqueId(
        function() return 'VT-' .. math.random(11111111, 99999999) end,
        existsQuery('walletid')
    )
end

function VantaCore.Player.CreateSerialNumber()
    return createUniqueId(
        function() return math.random(11111111, 99999999) end,
        existsQuery('serial')
    )
end

-- ─────────────────────────── export bridge ──────────────────────────────────

local function buildInterface(internalPlayer)
    if not internalPlayer then return nil end
    local iface, methods = {}, {}

    for methodName, handler in pairs(internalPlayer.Functions) do
        if isCallable(handler) then
            iface[methodName] = handler
            methods[methodName] = handler
        end
    end

    for fieldName, data in pairs(internalPlayer) do
        if fieldName ~= 'PlayerData' and fieldName ~= 'Functions' and fieldName ~= 'Offline' and not isCallable(data) then
            iface[fieldName] = data
        end
    end

    iface.PlayerData = internalPlayer.PlayerData
    iface.Functions = methods
    return iface
end

exports('GetPlayer', function(source)
    return buildInterface(VantaCore.Players[tonumber(source)])
end)

exports('GetPlayerByCitizenId', function(citizenid)
    return buildInterface(VantaCore.PlayersByCitizenId[citizenid])
end)

exports('GetOfflinePlayerByCitizenId', function(citizenid)
    return buildInterface(VantaCore.Player.GetOfflinePlayer(citizenid))
end)

exports('GetPlayerByLicense', function(license)
    return buildInterface(VantaCore.Player.GetPlayerByLicense(license))
end)

exports('GetOfflinePlayerByLicense', function(license)
    return buildInterface(VantaCore.Player.GetOfflinePlayerByLicense(license))
end)

exports('AddPlayerMethod', function(ids, methodName, handler)
    VantaCore.Functions.AddPlayerMethod(ids, methodName, handler)
end)

exports('AddPlayerField', function(ids, fieldName, data)
    VantaCore.Functions.AddPlayerField(ids, fieldName, data)
end)
