local ESX = exports['es_extended']:getSharedObject()
local portalOpen = false
local trafficMultiplier = 1.0

-- Key mapping for F10 key to trigger the portal command
RegisterKeyMapping('admin_portal', 'Open Admin Addon Dashboard', 'keyboard', 'F10')

RegisterCommand('admin_portal', function()
    TogglePortal()
end, false)

RegisterNetEvent('admin_portal:open', function()
    TogglePortal()
end)

function TogglePortal()
    if portalOpen then
        ClosePortal()
    else
        ESX.TriggerServerCallback('admin_portal:checkAdmin', function(isAdmin)
            if isAdmin then
                portalOpen = true
                SetNuiFocus(true, true)
                SendNUIMessage({ action = "open" })
            else
                TriggerEvent('chat:addMessage', {
                    color = {255, 0, 0},
                    multiline = true,
                    args = {"System", "You do not have permission to open the Admin Portal."}
                })
            end
        end)
    end
end

function ClosePortal()
    portalOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = "close" })
end

-- Background Traffic Loop
CreateThread(function()
    while true do
        SetPedDensityMultiplierThisFrame(trafficMultiplier)
        SetScenarioPedDensityMultiplierThisFrame(trafficMultiplier, trafficMultiplier)
        SetAmbientVehicleRangeMultiplierThisFrame(trafficMultiplier)
        SetParkedVehicleDensityMultiplierThisFrame(trafficMultiplier)
        SetRandomVehicleDensityMultiplierThisFrame(trafficMultiplier)
        SetVehicleDensityMultiplierThisFrame(trafficMultiplier)
        Wait(0)
    end
end)

-- NUI Callbacks
RegisterNUICallback('close', function(data, cb)
    ClosePortal()
    cb('ok')
end)

RegisterNUICallback('runCommand', function(data, cb)
    if data.cmd then
        ExecuteCommand(data.cmd)
    end
    cb('ok')
end)

RegisterNUICallback('giveCash', function(data, cb)
    if data.amount then
        TriggerServerEvent('admin_portal:giveCash', tonumber(data.amount))
    end
    cb('ok')
end)

RegisterNUICallback('giveWeapon', function(data, cb)
    if data.weapon then
        local playerPed = PlayerPedId()
        local weaponHash = GetHashKey(data.weapon)
        GiveWeaponToPed(playerPed, weaponHash, 250, false, true)
        ESX.ShowNotification('~g~Weapon ' .. data.weapon .. ' equipped with 250 ammo!')
    end
    cb('ok')
end)

RegisterNUICallback('clearWeapons', function(data, cb)
    local playerPed = PlayerPedId()
    RemoveAllPedWeapons(playerPed, true)
    ESX.ShowNotification('~y~All weapons cleared.')
    cb('ok')
end)

RegisterNUICallback('repairVehicle', function(data, cb)
    local playerPed = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(playerPed, false)
    if vehicle and vehicle ~= 0 then
        SetVehicleFixed(vehicle)
        SetVehicleDirtLevel(vehicle, 0.0)
        ESX.ShowNotification('~g~Vehicle fully repaired and washed!')
    else
        ESX.ShowNotification('~r~You are not in a vehicle!')
    end
    cb('ok')
end)

RegisterNUICallback('upgradeVehicle', function(data, cb)
    local playerPed = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(playerPed, false)
    if vehicle and vehicle ~= 0 then
        SetVehicleModKit(vehicle, 0)
        ToggleVehicleMod(vehicle, 18, true) -- Turbo
        SetVehicleMod(vehicle, 11, GetNumVehicleMods(vehicle, 11) - 1, false) -- Engine
        SetVehicleMod(vehicle, 12, GetNumVehicleMods(vehicle, 12) - 1, false) -- Brakes
        SetVehicleMod(vehicle, 13, GetNumVehicleMods(vehicle, 13) - 1, false) -- Transmission
        SetVehicleMod(vehicle, 15, GetNumVehicleMods(vehicle, 15) - 1, false) -- Suspension
        SetVehicleMod(vehicle, 16, GetNumVehicleMods(vehicle, 16) - 1, false) -- Armor
        SetVehicleWindowTint(vehicle, 1) -- Window Tint
        ESX.ShowNotification('~g~Vehicle performance upgraded to maximum!')
    else
        ESX.ShowNotification('~r~You are not in a vehicle!')
    end
    cb('ok')
end)

RegisterNUICallback('deleteVehicle', function(data, cb)
    local playerPed = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(playerPed, false)
    if vehicle and vehicle ~= 0 then
        SetEntityAsMissionEntity(vehicle, false, true)
        DeleteVehicle(vehicle)
        ESX.ShowNotification('~y~Vehicle deleted.')
    else
        ESX.ShowNotification('~r~You are not in a vehicle!')
    end
    cb('ok')
end)

RegisterNUICallback('teleportWaypoint', function(data, cb)
    local playerPed = PlayerPedId()
    local waypoint = GetFirstBlipInfoId(8) -- Waypoint blip ID
    if DoesBlipExist(waypoint) then
        local coords = GetBlipInfoIdCoords(waypoint)
        DoScreenFadeOut(500)
        Wait(600)
        
        SetEntityCoords(playerPed, coords.x, coords.y, coords.z + 2.0, false, false, false, true)
        
        -- Ground Z lookup helper
        local groundFound = false
        for height = 0, 800, 50 do
            local found, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, height + 0.0, false)
            if found then
                SetEntityCoords(playerPed, coords.x, coords.y, groundZ + 1.0, false, false, false, true)
                groundFound = true
                break
            end
            Wait(10)
        end
        if not groundFound then
            SetEntityCoords(playerPed, coords.x, coords.y, 100.0, false, false, false, true)
        end
        
        Wait(400)
        DoScreenFadeIn(500)
        ESX.ShowNotification('~g~Teleported to waypoint!')
    else
        ESX.ShowNotification('~r~No waypoint placed on map!')
    end
    cb('ok')
end)

RegisterNUICallback('teleportPreset', function(data, cb)
    local playerPed = PlayerPedId()
    local target = data.preset
    local coords = nil
    local heading = 0.0
    
    if target == 'airport' then
        coords = vector3(-1044.88, -2749.90, 20.36)
        heading = 329.61
    elseif target == 'legion' then
        coords = vector3(150.0, -1000.0, 29.5)
        heading = 350.0
    elseif target == 'sandyshores' then
        coords = vector3(1880.0, 3650.0, 33.0)
        heading = 270.0
    elseif target == 'paletobay' then
        coords = vector3(-430.0, 5990.0, 31.0)
        heading = 45.0
    end
    
    if coords then
        DoScreenFadeOut(500)
        Wait(600)
        SetEntityCoords(playerPed, coords.x, coords.y, coords.z, false, false, false, true)
        SetEntityHeading(playerPed, heading)
        Wait(400)
        DoScreenFadeIn(500)
        ESX.ShowNotification('~g~Teleported to ' .. target .. '!')
    end
    cb('ok')
end)

RegisterNUICallback('setTrafficDensity', function(data, cb)
    if data.value ~= nil then
        trafficMultiplier = tonumber(data.value) / 100.0
    end
    cb('ok')
end)

RegisterNUICallback('spawnVehicle', function(data, cb)
    if data.model then
        local playerPed = PlayerPedId()
        local coords = GetEntityCoords(playerPed)
        local heading = GetEntityHeading(playerPed)
        local model = GetHashKey(data.model)

        -- Load model
        RequestModel(model)
        while not HasModelLoaded(model) do Wait(10) end

        -- Spawn position slightly in front of player
        local spawnX = coords.x + GetEntityForwardX(playerPed) * 3.0
        local spawnY = coords.y + GetEntityForwardY(playerPed) * 3.0
        
        local vehicle = CreateVehicle(model, spawnX, spawnY, coords.z, heading, true, false)
        SetEntityAsMissionEntity(vehicle, true, true)
        
        -- Warp player inside
        TaskWarpPedIntoVehicle(playerPed, vehicle, -1)
        
        ESX.ShowNotification('~g~Vehicle ' .. data.model .. ' spawned!')
    end
    cb('ok')
end)

RegisterNUICallback('setJob', function(data, cb)
    if data.job and data.grade then
        TriggerServerEvent('admin_portal:setJob', data.job, tonumber(data.grade))
    end
    cb('ok')
end)
