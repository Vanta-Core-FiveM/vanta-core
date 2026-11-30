-- Database setup. On startup Vanta Core creates its tables from vanta.sql and applies schema updates
-- (sql/migrations) to existing databases, so a server needs no manual SQL import.
-- Turn it off with VantaCore.Config.Database.AutoSetup = false to manage the schema yourself.
--
-- Other resources can set up their own tables the same way:
--   exports['vanta-core']:ExecuteSqlFile(GetCurrentResourceName(), 'schema.sql')

VantaDatabase = {}

local resourceName = GetCurrentResourceName()
local ready = promise.new()

local function log(message, isError)
    print(('^%d[%s:database]^0 %s'):format(isError and 1 or 2, resourceName, message))
end

--- Splits SQL text into single statements on `;`, ignoring semicolons inside quotes, backticks and
--- comments (`-- `, `#`, `/* */`). oxmysql runs one statement per query unless multipleStatements is on.
--- @param sql string
--- @return string[]
function VantaDatabase.SplitStatements(sql)
    local statements, current = {}, {}
    local i, len = 1, #sql
    local quote = nil -- the quote character we are inside, if any

    local function flush()
        local statement = table.concat(current):match('^%s*(.-)%s*$')
        if statement ~= '' then statements[#statements + 1] = statement end
        current = {}
    end

    while i <= len do
        local c = sql:sub(i, i)
        local nextChar = sql:sub(i + 1, i + 1)
        if quote then
            current[#current + 1] = c
            if c == '\\' and quote ~= '`' then -- escaped character inside '...' or "..."
                current[#current + 1] = nextChar
                i = i + 1
            elseif c == quote then
                if nextChar == quote then -- doubled quote ('') is an escaped quote
                    current[#current + 1] = nextChar
                    i = i + 1
                else
                    quote = nil
                end
            end
        elseif c == "'" or c == '"' or c == '`' then
            quote = c
            current[#current + 1] = c
        elseif (c == '-' and nextChar == '-' and sql:sub(i + 2, i + 2):match('[%s]')) or c == '#' then
            local lineEnd = sql:find('\n', i, true) or len
            i = lineEnd -- drop the comment, keep the newline
            current[#current + 1] = '\n'
        elseif c == '/' and nextChar == '*' then
            local closeAt = sql:find('*/', i + 2, true)
            i = closeAt and closeAt + 1 or len
            current[#current + 1] = ' '
        elseif c == ';' then
            flush()
        else
            current[#current + 1] = c
        end
        i = i + 1
    end
    flush()
    return statements
end

--- Runs every statement in a resource's .sql file, in order, stopping at the first error.
--- @param resource string resource that contains the file
--- @param file string path inside that resource
--- @return boolean ok, string? err
function VantaDatabase.ExecuteFile(resource, file)
    local sql = LoadResourceFile(resource, file)
    if not sql then return false, ('%s/%s not found'):format(resource, file) end
    local statements = VantaDatabase.SplitStatements(sql)
    for i = 1, #statements do
        local ok, result = pcall(MySQL.query.await, statements[i])
        if not ok or result == nil then
            return false, ('%s/%s, statement %d: %s'):format(resource, file, i, tostring(result))
        end
    end
    return true
end

local function columnExists(tableName, column)
    return (MySQL.scalar.await([[SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ?]], { tableName, column }) or 0) > 0
end

-- Schema updates for databases created by older versions. Each one knows whether it is already in place,
-- so fresh databases (which vanta.sql creates in the final shape) skip them.
local migrations = {
    {
        file = 'sql/migrations/001_unique_id_indexes.sql',
        description = 'indexed columns for unique character ids',
        isApplied = function() return columnExists('players', 'vanta_phone') end,
    },
}

local function setup()
    if VantaCore.Config.Database and VantaCore.Config.Database.AutoSetup == false then return end

    -- CREATE TABLE IF NOT EXISTS: creates what is missing, leaves existing tables alone
    local ok, err = VantaDatabase.ExecuteFile(resourceName, 'vanta.sql')
    if not ok then
        return log('Could not create tables: ' .. err, true)
    end

    for i = 1, #migrations do
        local migration = migrations[i]
        if not migration.isApplied() then
            log(('Updating database: %s (%s)...'):format(migration.description, migration.file))
            local applied, migrationErr = VantaDatabase.ExecuteFile(resourceName, migration.file)
            if applied then
                log('Done.')
            else
                log(('Update failed: %s'):format(migrationErr), true)
            end
        end
    end
end

--- Blocks the calling thread until setup has finished (successfully or not).
function VantaDatabase.AwaitReady()
    Citizen.Await(ready)
end

local function run()
    CreateThread(function()
        local ok, err = pcall(setup)
        if not ok then log('Setup error: ' .. tostring(err), true) end
        ready:resolve(true)
    end)
end

if MySQL.ready then MySQL.ready(run) else run() end

exports('ExecuteSqlFile', function(resource, file)
    VantaDatabase.AwaitReady()
    return VantaDatabase.ExecuteFile(resource, file)
end)
