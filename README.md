# Vanta Core

Vanta Core is a FiveM roleplay framework core. It is a fork of [QBCore](https://github.com/qbcore-fivem/qb-core), refactored for speed and security and maintained by the [Vanta Core](https://github.com/Vanta-Core-FiveM) organization.

## Requirements

- A FiveM server (build with `lua54` support)
- [oxmysql](https://github.com/overextended/oxmysql)

## Installation

1. Put this folder in your server's `resources` directory as `vanta-core`.
2. Add `ensure vanta-core` to your `server.cfg`, after `oxmysql`.
3. Optional: set the language with `setr vanta_locale "en"` (the old `qb_locale` convar still works).

### Database

There is nothing to import. On startup Vanta Core creates its tables (`players`, `bans`, `player_contacts`) if they
don't exist, and applies schema updates from `sql/migrations` to databases made by older versions or by QBCore.
Existing tables and data are left in place. To manage the schema yourself, set
`VantaCore.Config.Database.AutoSetup = false` and import `vanta.sql` and the migrations by hand.

Other resources can set up their own tables the same way:

```lua
exports['vanta-core']:ExecuteSqlFile(GetCurrentResourceName(), 'schema.sql')
```

### Permissions

Permission groups are `vanta.<group>`, for example:

```cfg
add_principal identifier.license:xxxxxxxx vanta.admin
add_ace group.admin vanta.join allow   # may join while the server is closed
```

## Running QBCore resources

While `VantaCore.Config.Compat.QBCore` is `true` (the default), Vanta Core also answers as `qb-core`:

- `exports['qb-core']:GetCoreObject()` and every other `qb-core` export
- the `QBCore:*` events, in both directions (and the old `qb-core:client:DrawText` family)
- existing `qbcore.<group>` principals and the `qbadmin.join` ace from older `server.cfg` files

Resources that load files from the core by path, such as `'@qb-core/shared/locale.lua'` in their `fxmanifest.lua`, need that line changed to `'@vanta-core/shared/locale.lua'`.

The resources the core calls into (inventory, banking, vehicle keys, logs, phone) are set in `VantaCore.Config.Integrations`, so you can point them at Vanta versions as you replace them.

Once every resource on your server uses the Vanta names, set `VantaCore.Config.Compat.QBCore = false`.

## Credits

Vanta Core is built on QBCore by the QBCore Framework team and its contributors, which in turn builds on ESX. The full history of their work is kept in this repository's git log.

## License

    Vanta Core
    Copyright (C) 2026 Vanta Core contributors

    Based on QBCore Framework
    Copyright (C) 2015-2022 ESX (Jérémie N'gadi), Joshua Eger

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>
