CreateThread(function()
    while true do
        local sleep = 1000
        if LocalPlayer.state.isLoggedIn then
            sleep = (1000 * 60) * VantaCore.Config.UpdateInterval
            TriggerServerEvent('Vanta:UpdatePlayer')
        end
        Wait(sleep)
    end
end)

CreateThread(function()
    while true do
        if LocalPlayer.state.isLoggedIn then
            if (VantaCore.PlayerData.metadata['hunger'] <= 0 or VantaCore.PlayerData.metadata['thirst'] <= 0) and not (VantaCore.PlayerData.metadata['isdead'] or VantaCore.PlayerData.metadata['inlaststand']) then
                local ped = PlayerPedId()
                local currentHealth = GetEntityHealth(ped)
                local decreaseThreshold = math.random(5, 10)
                SetEntityHealth(ped, currentHealth - decreaseThreshold)
            end
        end
        Wait(VantaCore.Config.StatusInterval)
    end
end)
