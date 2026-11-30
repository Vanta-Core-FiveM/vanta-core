fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'vanta-core'
author 'Vanta Core'
description 'Vanta Core: FiveM roleplay framework core, forked from QBCore'
version '1.0.0'
repository 'https://github.com/Vanta-Core-FiveM/vanta-core'

-- Lets resources that still use exports['qb-core'] / dependency 'qb-core' run on Vanta Core.
-- See VantaCore.Config.Compat in config.lua.
provide 'qb-core'

shared_scripts {
    'config.lua',
    'compat/qb/shared.lua',
    'shared/locale.lua',
    'locale/en.lua',
    'locale/*.lua',
    'shared/main.lua',
    'shared/functions.lua',
    'shared/items.lua',
    'shared/jobs.lua',
    'shared/vehicles.lua',
    'shared/gangs.lua',
    'shared/weapons.lua',
    'shared/locations.lua'
}

client_scripts {
    'client/functions.lua',
    'client/loops.lua',
    'client/events.lua',
    'client/drawtext.lua',
    'compat/qb/client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/database.lua', -- first: other files wait for it
    'server/functions.lua',
    'server/player.lua',
    'server/events.lua',
    'server/commands.lua',
    'server/exports.lua',
    'server/debug.lua',
    'compat/qb/server.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/css/style.css',
    'html/css/drawtext.css',
    'html/js/*.js'
}

dependency 'oxmysql'
