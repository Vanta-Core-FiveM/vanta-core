VantaCore = {}
VantaCore.Config = {}

VantaCore.Config.MaxPlayers = GetConvarInt('sv_maxclients', 48) -- Gets max players from config file, default 48
VantaCore.Config.DefaultSpawn = vector4(-1035.71, -2731.87, 12.86, 0.0)
VantaCore.Config.UpdateInterval = 5                             -- how often to update player data in minutes
VantaCore.Config.StatusInterval = 5000                          -- how often to check hunger/thirst status in milliseconds
VantaCore.Config.Locale = GetConvar('vanta_locale', GetConvar('qb_locale', 'en')) -- set with `setr vanta_locale "de"` in server.cfg (old qb_locale still works)
VantaCore.Config.Debug = GetConvar('vanta_debug', 'false') == 'true'                 -- `set vanta_debug "true"` prints a line for every player save

-- On startup, create Vanta Core's tables if they don't exist and apply schema updates to older databases.
-- Set to false if you manage the database yourself (then import vanta.sql and sql/migrations by hand).
VantaCore.Config.Database = {}
VantaCore.Config.Database.AutoSetup = true

-- Compatibility with QBCore resources. While enabled, Vanta Core also answers to exports['qb-core'],
-- the QBCore:* event names and the qbcore.* ace groups, so existing qb-* scripts keep working.
-- Turn it off once every resource on your server has been ported to Vanta Core.
VantaCore.Config.Compat = {}
VantaCore.Config.Compat.QBCore = true

-- Resources and events Vanta Core talks to. Point these at your own resources when you replace them.
VantaCore.Config.Integrations = {
    Inventory            = 'vanta-inventory',                 -- LoadInventory / SaveInventory / HasItem / UseItem exports ('qb-inventory' if you still run that)
    Banking              = 'qb-banking',                      -- society accounts for paychecks (Money.PayCheckSociety)
    VehicleKeys          = 'vanta-vehiclekeys',               -- HasKeys export, used for vehicle enter/exit info
    LogEvent             = 'qb-log:server:CreateLog',         -- server event that receives log messages
    PhoneRemoveBankEvent = 'qb-phone:client:RemoveBankMoney', -- client event fired when bank money is removed
}

VantaCore.Config.Money = {}
VantaCore.Config.Money.MoneyTypes = { cash = 500, bank = 5000, crypto = 0 } -- type = startamount - Add or remove money types for your server (for ex. blackmoney = 0), remember once added it will not be removed from the database!
VantaCore.Config.Money.DontAllowMinus = { 'cash', 'crypto' }                -- Money that is not allowed going in minus
VantaCore.Config.Money.MinusLimit = -5000                                   -- The maximum amount you can be negative
VantaCore.Config.Money.PayCheckTimeOut = 10                                 -- The time in minutes that it will give the paycheck
VantaCore.Config.Money.PayCheckSociety = false                              -- If true paycheck will come from the society account that the player is employed at, requires the Integrations.Banking resource

VantaCore.Config.Player = {}
VantaCore.Config.Player.HungerRate = 4.2 -- Rate at which hunger goes down.
VantaCore.Config.Player.ThirstRate = 3.8 -- Rate at which thirst goes down.
VantaCore.Config.Player.Bloodtypes = {
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-',
}

VantaCore.Config.Player.PlayerDefaults = {
    citizenid = function() return VantaCore.Player.CreateCitizenId() end,
    cid = 1,
    money = function()
        local moneyDefaults = {}
        for moneytype, startamount in pairs(VantaCore.Config.Money.MoneyTypes) do
            moneyDefaults[moneytype] = startamount
        end
        return moneyDefaults
    end,
    optin = true,
    charinfo = {
        firstname = 'Firstname',
        lastname = 'Lastname',
        birthdate = '00-00-0000',
        gender = 0,
        nationality = 'USA',
        phone = function() return VantaCore.Functions.CreatePhoneNumber() end,
        account = function() return VantaCore.Functions.CreateAccountNumber() end
    },
    job = {
        name = 'unemployed',
        label = 'Civilian',
        payment = 10,
        type = 'none',
        onduty = false,
        isboss = false,
        grade = {
            name = 'Freelancer',
            level = 0
        }
    },
    gang = {
        name = 'none',
        label = 'No Gang Affiliation',
        isboss = false,
        grade = {
            name = 'none',
            level = 0
        }
    },
    metadata = {
        hunger = 100,
        thirst = 100,
        stress = 0,
        isdead = false,
        inlaststand = false,
        armor = 0,
        ishandcuffed = false,
        tracker = false,
        injail = 0,
        jailitems = {},
        status = {},
        phone = {},
        rep = {},
        currentapartment = nil,
        callsign = 'NO CALLSIGN',
        bloodtype = function() return VantaCore.Config.Player.Bloodtypes[math.random(1, #VantaCore.Config.Player.Bloodtypes)] end,
        fingerprint = function() return VantaCore.Player.CreateFingerId() end,
        walletid = function() return VantaCore.Player.CreateWalletId() end,
        criminalrecord = {
            hasRecord = false,
            date = nil
        },
        licences = {
            driver = true,
            business = false,
            weapon = false
        },
        inside = {
            house = nil,
            apartment = {
                apartmentType = nil,
                apartmentId = nil,
            }
        },
        phonedata = {
            SerialNumber = function() return VantaCore.Player.CreateSerialNumber() end,
            InstalledApps = {}
        }
    },
    position = VantaCore.Config.DefaultSpawn,
    items = {},
}

VantaCore.Config.Server = {}                                    -- General server config
VantaCore.Config.Server.Closed = false                          -- Set server closed (no one can join except people with ace permission 'vanta.join')
VantaCore.Config.Server.ClosedReason = 'Server Closed'          -- Reason message to display when people can't join the server
VantaCore.Config.Server.Uptime = 0                              -- Time the server has been up.
VantaCore.Config.Server.Whitelist = false                       -- Enable or disable whitelist on the server
VantaCore.Config.Server.WhitelistPermission = 'admin'           -- Permission that's able to enter the server when the whitelist is on
VantaCore.Config.Server.PVP = true                              -- Enable or disable pvp on the server (Ability to shoot other players)
VantaCore.Config.Server.Discord = ''                            -- Discord invite link
VantaCore.Config.Server.CheckDuplicateLicense = true            -- Check for duplicate rockstar license on join
VantaCore.Config.Server.Permissions = { 'god', 'admin', 'mod' } -- Add as many groups as you want here after creating them in your server.cfg
-- The client vehicle-spawn callbacks (Vanta:Server:SpawnVehicle / CreateVehicle) are admin tooling; normal players are refused.
-- `set vanta_client_vehicle_spawn "false"` in server.cfg turns them off for everyone. /car does not use them.
VantaCore.Config.Server.ClientVehicleSpawn = GetConvar('vanta_client_vehicle_spawn', 'true') ~= 'false'
VantaCore.Config.Server.ClientVehicleSpawnPermission = 'admin'  -- permission needed to use them

VantaCore.Config.Commands = {}                                  -- Command Configuration
VantaCore.Config.Commands.OOCColor = { 255, 151, 133 }          -- RGB color code for the OOC command

-- Look shared by every Vanta screen (notifications, HUD, inventory, menus...)
VantaCore.Config.UI = {}
VantaCore.Config.UI.Accent = '#8b5cf6' -- the one highlight colour: selected items, primary buttons, focus

VantaCore.Config.Notify = {}

VantaCore.Config.Notify.NotificationStyling = {
    group = false,      -- the same message again shows a counter instead of another copy
    position = 'right', -- top-left | top-right | bottom-left | bottom-right | top | bottom | left | right | center
    progress = true     -- countdown line along the bottom of each notification
}

-- Notification types. `classes` picks the colour (success, primary, warning, error, police, ambulance) and
-- `icon` the symbol: check, info, alert, x, shield, cross, and any other icon name in html/js/icons.js.
-- (Old Material Icons / Font Awesome names such as check_circle or fas fa-ambulance still work.)
VantaCore.Config.Notify.VariantDefinitions = {
    success   = { classes = 'success', icon = 'check' },
    primary   = { classes = 'primary', icon = 'info' },
    warning   = { classes = 'warning', icon = 'alert' },
    error     = { classes = 'error', icon = 'x' },
    police    = { classes = 'police', icon = 'shield' },
    ambulance = { classes = 'ambulance', icon = 'cross' },
}
