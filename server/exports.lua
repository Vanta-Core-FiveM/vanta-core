-- Runtime changes to shared data (jobs, items and gangs added, changed or removed through the exports
-- below after the resource started). Clients already load the shared files themselves, so a player who
-- joins later only needs these changes. The old code sent every joining player the entire Shared table.
local sharedChanges = {} -- [tableName] = { set = { [key] = value }, removed = { [key] = true } }

local function recordSharedChange(tableName, key, value)
    local changes = sharedChanges[tableName]
    if not changes then
        changes = { set = {}, removed = {} }
        sharedChanges[tableName] = changes
    end
    changes.set[key] = value
    changes.removed[key] = value == nil or nil
end

local function broadcastShared(tableName, key, value)
    recordSharedChange(tableName, key, value)
    TriggerClientEvent('Vanta:Client:OnSharedUpdate', -1, tableName, key, value)
end

local function broadcastSharedMultiple(tableName, values)
    for key, value in pairs(values) do
        recordSharedChange(tableName, key, value)
    end
    TriggerClientEvent('Vanta:Client:OnSharedUpdateMultiple', -1, tableName, values)
end

-- Sent when a character loads: by then the client's scripts are running and can receive it.
AddEventHandler('Vanta:Server:PlayerLoaded', function(player)
    local src = player.PlayerData.source
    for tableName, changes in pairs(sharedChanges) do
        if next(changes.set) then
            TriggerClientEvent('Vanta:Client:OnSharedUpdateMultiple', src, tableName, changes.set)
        end
        for key in pairs(changes.removed) do
            TriggerClientEvent('Vanta:Client:OnSharedUpdate', src, tableName, key, nil)
        end
    end
end)

-- Add or change (a) method(s) in the VantaCore.Functions table
local function SetMethod(methodName, handler)
    if type(methodName) ~= 'string' then
        return false, 'invalid_method_name'
    end
    if VantaCore.Functions[methodName] ~= nil then
        return false, 'method_exists'
    end
    VantaCore.Functions[methodName] = handler
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success'
end

VantaCore.Functions.SetMethod = SetMethod
exports('SetMethod', SetMethod)

-- Add or change (a) field(s) in the VantaCore table
local function SetField(fieldName, data)
    if type(fieldName) ~= 'string' then
        return false, 'invalid_field_name'
    end
    if VantaCore[fieldName] ~= nil then
        return false, 'field_exists'
    end
    VantaCore[fieldName] = data
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success'
end

VantaCore.Functions.SetField = SetField
exports('SetField', SetField)

-- Single add job function which should only be used if you planning on adding a single job
local function AddJob(jobName, job)
    if type(jobName) ~= 'string' then
        return false, 'invalid_job_name'
    end

    if VantaCore.Shared.Jobs[jobName] then
        return false, 'job_exists'
    end

    VantaCore.Shared.Jobs[jobName] = job

    broadcastShared('Jobs', jobName, job)
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success'
end

VantaCore.Functions.AddJob = AddJob
exports('AddJob', AddJob)

-- Multiple Add Jobs
local function AddJobs(jobs)
    for key, value in pairs(jobs) do
        if type(key) ~= 'string' then return false, 'invalid_job_name', value end
        if VantaCore.Shared.Jobs[key] then return false, 'job_exists', value end
    end
    for key, value in pairs(jobs) do
        VantaCore.Shared.Jobs[key] = value
    end
    broadcastSharedMultiple('Jobs', jobs)
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success', nil
end

VantaCore.Functions.AddJobs = AddJobs
exports('AddJobs', AddJobs)

-- Single Remove Job
local function RemoveJob(jobName)
    if type(jobName) ~= 'string' then
        return false, 'invalid_job_name'
    end

    if not VantaCore.Shared.Jobs[jobName] then
        return false, 'job_not_exists'
    end

    VantaCore.Shared.Jobs[jobName] = nil

    broadcastShared('Jobs', jobName, nil)
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success'
end

VantaCore.Functions.RemoveJob = RemoveJob
exports('RemoveJob', RemoveJob)

-- Single Update Job
local function UpdateJob(jobName, job)
    if type(jobName) ~= 'string' then
        return false, 'invalid_job_name'
    end

    if not VantaCore.Shared.Jobs[jobName] then
        return false, 'job_not_exists'
    end

    VantaCore.Shared.Jobs[jobName] = job

    broadcastShared('Jobs', jobName, job)
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success'
end

VantaCore.Functions.UpdateJob = UpdateJob
exports('UpdateJob', UpdateJob)

-- Single add item
local function AddItem(itemName, item)
    if type(itemName) ~= 'string' then
        return false, 'invalid_item_name'
    end

    if VantaCore.Shared.Items[itemName] then
        return false, 'item_exists'
    end

    VantaCore.Shared.Items[itemName] = item

    broadcastShared('Items', itemName, item)
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success'
end

VantaCore.Functions.AddItem = AddItem
exports('AddItem', AddItem)

-- Single update item
local function UpdateItem(itemName, item)
    if type(itemName) ~= 'string' then
        return false, 'invalid_item_name'
    end
    if not VantaCore.Shared.Items[itemName] then
        return false, 'item_not_exists'
    end
    VantaCore.Shared.Items[itemName] = item
    broadcastShared('Items', itemName, item)
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success'
end

VantaCore.Functions.UpdateItem = UpdateItem
exports('UpdateItem', UpdateItem)

-- Multiple Add Items
local function AddItems(items)
    for key, value in pairs(items) do
        if type(key) ~= 'string' then return false, 'invalid_item_name', value end
        if VantaCore.Shared.Items[key] then return false, 'item_exists', value end
    end
    for key, value in pairs(items) do
        VantaCore.Shared.Items[key] = value
    end
    broadcastSharedMultiple('Items', items)
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success', nil
end

VantaCore.Functions.AddItems = AddItems
exports('AddItems', AddItems)

-- Single Remove Item
local function RemoveItem(itemName)
    if type(itemName) ~= 'string' then
        return false, 'invalid_item_name'
    end

    if not VantaCore.Shared.Items[itemName] then
        return false, 'item_not_exists'
    end

    VantaCore.Shared.Items[itemName] = nil

    broadcastShared('Items', itemName, nil)
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success'
end

VantaCore.Functions.RemoveItem = RemoveItem
exports('RemoveItem', RemoveItem)

-- Single Add Gang
local function AddGang(gangName, gang)
    if type(gangName) ~= 'string' then
        return false, 'invalid_gang_name'
    end

    if VantaCore.Shared.Gangs[gangName] then
        return false, 'gang_exists'
    end

    VantaCore.Shared.Gangs[gangName] = gang

    broadcastShared('Gangs', gangName, gang)
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success'
end

VantaCore.Functions.AddGang = AddGang
exports('AddGang', AddGang)

-- Multiple Add Gangs
local function AddGangs(gangs)
    for key, value in pairs(gangs) do
        if type(key) ~= 'string' then return false, 'invalid_gang_name', value end
        if VantaCore.Shared.Gangs[key] then return false, 'gang_exists', value end
    end
    for key, value in pairs(gangs) do
        VantaCore.Shared.Gangs[key] = value
    end
    broadcastSharedMultiple('Gangs', gangs)
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success', nil
end

VantaCore.Functions.AddGangs = AddGangs
exports('AddGangs', AddGangs)

-- Single Remove Gang
local function RemoveGang(gangName)
    if type(gangName) ~= 'string' then
        return false, 'invalid_gang_name'
    end

    if not VantaCore.Shared.Gangs[gangName] then
        return false, 'gang_not_exists'
    end

    VantaCore.Shared.Gangs[gangName] = nil

    broadcastShared('Gangs', gangName, nil)
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success'
end

VantaCore.Functions.RemoveGang = RemoveGang
exports('RemoveGang', RemoveGang)

-- Single Update Gang
local function UpdateGang(gangName, gang)
    if type(gangName) ~= 'string' then
        return false, 'invalid_gang_name'
    end

    if not VantaCore.Shared.Gangs[gangName] then
        return false, 'gang_not_exists'
    end

    VantaCore.Shared.Gangs[gangName] = gang

    broadcastShared('Gangs', gangName, gang)
    TriggerEvent('Vanta:Server:UpdateObject')
    return true, 'success'
end

VantaCore.Functions.UpdateGang = UpdateGang
exports('UpdateGang', UpdateGang)

local resourceName = GetCurrentResourceName()
local function GetCoreVersion(InvokingResource)
    local resourceVersion = GetResourceMetadata(resourceName, 'version')
    if InvokingResource and InvokingResource ~= '' then
        print(('%s called Vanta Core version check: %s'):format(InvokingResource or 'Unknown Resource', resourceVersion))
    end
    return resourceVersion
end

VantaCore.Functions.GetCoreVersion = GetCoreVersion
exports('GetCoreVersion', GetCoreVersion)

local function ExploitBan(playerId, origin)
    local name = GetPlayerName(playerId)
    MySQL.insert('INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)', {
        name,
        VantaCore.Functions.GetIdentifier(playerId, 'license'),
        VantaCore.Functions.GetIdentifier(playerId, 'discord'),
        VantaCore.Functions.GetIdentifier(playerId, 'ip'),
        origin,
        2147483647,
        'Anti Cheat'
    })
    DropPlayer(playerId, Lang:t('info.exploit_banned', { discord = VantaCore.Config.Server.Discord }))
    TriggerEvent(VantaCore.Config.Integrations.LogEvent, 'anticheat', 'Anti-Cheat', 'red', name .. ' has been banned for exploiting ' .. origin, true)
end

exports('ExploitBan', ExploitBan)
