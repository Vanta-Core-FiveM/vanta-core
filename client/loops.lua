-- Hunger/thirst drain and saving run on the server (server/events.lua). This loop only applies
-- the health penalty while the player is starving or dehydrated.
CreateThread(function()
    while true do
        if LocalPlayer.state.isLoggedIn then
            local metadata = VantaCore.PlayerData.metadata
            if metadata and (metadata.hunger <= 0 or metadata.thirst <= 0) and not (metadata.isdead or metadata.inlaststand) then
                local ped = PlayerPedId()
                local currentHealth = GetEntityHealth(ped)
                local decreaseThreshold = math.random(5, 10)
                SetEntityHealth(ped, currentHealth - decreaseThreshold)
            end
        end
        Wait(VantaCore.Config.StatusInterval)
    end
end)
