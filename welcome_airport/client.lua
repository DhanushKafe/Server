local ESX = exports['es_extended']:getSharedObject()

-- Welcome Guide settings
local guidePed = nil
local pedModel = `s_m_y_airport_01`
local pedCoords = vector3(-1044.88, -2749.90, 20.36)
local pedHeading = 329.61
local vehicleSpawnCoords = vector4(-1041.5, -2743.0, 21.36, 330.0)

-- Rental Agent settings
local rentalPed = nil
local rentalPedModel = `a_m_y_business_02`
local rentalPedCoords = vector3(-1047.90, -2746.80, 20.36)
local rentalPedHeading = 329.61
local rentalVehicleSpawnCoords = vector4(-1052.5, -2739.0, 20.36, 330.0)

local menuOpen = false
local activeRentalVehicle = nil

-- Create welcome guide ped
CreateThread(function()
    RequestModel(pedModel)
    while not HasModelLoaded(pedModel) do Wait(10) end

    guidePed = CreatePed(4, pedModel, pedCoords.x, pedCoords.y, pedCoords.z, pedHeading, false, true)
    SetEntityHeading(guidePed, pedHeading)
    FreezeEntityPosition(guidePed, true)
    SetEntityInvincible(guidePed, true)
    SetBlockingOfNonTemporaryEvents(guidePed, true)

    -- Play a relaxed idle animation
    local dict = "amb@world_human_cop_idle@male@idle_b"
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do Wait(10) end
    TaskPlayAnim(guidePed, dict, "idle_d", 8.0, -8.0, -1, 1, 0, false, false, false)
end)

-- Create rental agent ped
CreateThread(function()
    RequestModel(rentalPedModel)
    while not HasModelLoaded(rentalPedModel) do Wait(10) end

    rentalPed = CreatePed(4, rentalPedModel, rentalPedCoords.x, rentalPedCoords.y, rentalPedCoords.z, rentalPedHeading, false, true)
    SetEntityHeading(rentalPed, rentalPedHeading)
    FreezeEntityPosition(rentalPed, true)
    SetEntityInvincible(rentalPed, true)
    SetBlockingOfNonTemporaryEvents(rentalPed, true)

    -- Play a relaxed idle animation
    local dict = "amb@world_human_cop_idle@male@idle_b"
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do Wait(10) end
    TaskPlayAnim(rentalPed, dict, "idle_d", 8.0, -8.0, -1, 1, 0, false, false, false)
end)

-- Create welcome map blip
CreateThread(function()
    local blip = AddBlipForCoord(pedCoords.x, pedCoords.y, pedCoords.z)
    SetBlipSprite(blip, 407) -- Info icon
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, 0.9)
    SetBlipColour(blip, 18) -- Blue/light blue
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Airport Welcome Center")
    EndTextCommandSetBlipName(blip)
end)

-- Create rental map blip
CreateThread(function()
    local blip = AddBlipForCoord(rentalPedCoords.x, rentalPedCoords.y, rentalPedCoords.z)
    SetBlipSprite(blip, 225) -- Car icon
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, 0.8)
    SetBlipColour(blip, 18) -- Blue/light blue
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Airport Vehicle Rentals")
    EndTextCommandSetBlipName(blip)
end)

-- Distance check loop
CreateThread(function()
    while true do
        local sleep = 1000
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        
        -- Guide Ped interaction
        local distGuide = #(playerCoords - pedCoords)
        if distGuide < 10.0 then
            sleep = 0
            DrawMarker(27, pedCoords.x, pedCoords.y, pedCoords.z - 0.95, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.2, 1.2, 1.2, 0, 150, 255, 100, false, true, 2, false, nil, nil, false)
            
            if distGuide < 2.0 then
                if not menuOpen then
                    ESX.ShowHelpNotification("Press ~INPUT_CONTEXT~ to talk to the Welcome Guide")
                    
                    if IsControlJustPressed(0, 38) then -- E
                        OpenWelcomeMenu()
                    end
                end
            end
        end

        -- Rental Ped interaction
        local distRental = #(playerCoords - rentalPedCoords)
        if distRental < 10.0 then
            sleep = 0
            DrawMarker(27, rentalPedCoords.x, rentalPedCoords.y, rentalPedCoords.z - 0.95, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.2, 1.2, 1.2, 255, 150, 0, 100, false, true, 2, false, nil, nil, false)
            
            if distRental < 2.0 then
                if not menuOpen then
                    ESX.ShowHelpNotification("Press ~INPUT_CONTEXT~ to talk to the Rental Agent")
                    
                    if IsControlJustPressed(0, 38) then -- E
                        OpenRentalMenu()
                    end
                end
            end
        end
        
        Wait(sleep)
    end
end)

function OpenWelcomeMenu()
    menuOpen = true
    ESX.TriggerServerCallback('welcome_airport:checkClaim', function(claimed)
        SendNUIMessage({
            action = "open",
            claimed = claimed
        })
        SetNuiFocus(true, true)
    end)
end

function OpenRentalMenu()
    menuOpen = true
    SendNUIMessage({
        action = "openRental"
    })
    SetNuiFocus(true, true)
end

-- NUI Callbacks
RegisterNUICallback('close', function(data, cb)
    menuOpen = false
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('claimPack', function(data, cb)
    TriggerServerEvent('welcome_airport:claimPack')
    cb('ok')
end)

RegisterNUICallback('spawnVehicle', function(data, cb)
    local playerPed = PlayerPedId()
    local model = `faggio` -- Starter Scooter

    -- Load vehicle model
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(10) end

    -- Spawn vehicle
    local vehicle = CreateVehicle(model, vehicleSpawnCoords.x, vehicleSpawnCoords.y, vehicleSpawnCoords.z, vehicleSpawnCoords.w, true, false)
    SetEntityAsMissionEntity(vehicle, true, true)
    
    -- Set player inside
    TaskWarpPedIntoVehicle(playerPed, vehicle, -1)
    
    ESX.ShowNotification('~g~Your starter scooter has been spawned! Drive safe.')
    
    -- Close NUI
    menuOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = "close" })
    
    cb('ok')
end)

RegisterNUICallback('rentVehicle', function(data, cb)
    local vehicleName = data.vehicle
    local price = data.price
    
    ESX.TriggerServerCallback('welcome_airport:rentVehicle', function(success)
        if success then
            local playerPed = PlayerPedId()
            local model = GetHashKey(vehicleName)

            -- Load vehicle model
            RequestModel(model)
            while not HasModelLoaded(model) do Wait(10) end

            -- Clean up old rental vehicle if exists
            if activeRentalVehicle and DoesEntityExist(activeRentalVehicle) then
                SetEntityAsMissionEntity(activeRentalVehicle, false, true)
                DeleteVehicle(activeRentalVehicle)
                ESX.ShowNotification('~y~Your previous rental vehicle has been returned.')
            end

            -- Spawn vehicle
            local vehicle = CreateVehicle(model, rentalVehicleSpawnCoords.x, rentalVehicleSpawnCoords.y, rentalVehicleSpawnCoords.z, rentalVehicleSpawnCoords.w, true, false)
            SetEntityAsMissionEntity(vehicle, true, true)
            activeRentalVehicle = vehicle
            
            -- Set player inside
            TaskWarpPedIntoVehicle(playerPed, vehicle, -1)
            
            ESX.ShowNotification('~g~You rented a ' .. vehicleName .. ' for 30 minutes! Drive safe.')
            
            -- Close NUI
            menuOpen = false
            SetNuiFocus(false, false)
            SendNUIMessage({ action = "close" })

            -- Start 30 minutes timer thread
            CreateThread(function()
                local thisVehicle = vehicle
                local secondsRemaining = 30 * 60 -- 1800 seconds
                
                -- Show timer UI
                SendNUIMessage({
                    action = "showTimer"
                })

                while secondsRemaining > 0 and DoesEntityExist(thisVehicle) and activeRentalVehicle == thisVehicle do
                    -- Format MM:SS
                    local minutes = math.floor(secondsRemaining / 60)
                    local seconds = secondsRemaining % 60
                    local timeString = string.format("%02d:%02d", minutes, seconds)
                    
                    SendNUIMessage({
                        action = "updateTimer",
                        time = timeString
                    })

                    -- Expire warning at 1 minute (60 seconds)
                    if secondsRemaining == 60 then
                        ESX.ShowNotification('~y~Warning: Your rental vehicle will expire in 1 minute!')
                    end

                    Wait(1000)
                    secondsRemaining = secondsRemaining - 1
                end

                -- Hide timer UI
                SendNUIMessage({
                    action = "hideTimer"
                })

                -- Expire if timer reached 0 and vehicle still exists and is the active rental
                if secondsRemaining <= 0 and DoesEntityExist(thisVehicle) and activeRentalVehicle == thisVehicle then
                    SetEntityAsMissionEntity(thisVehicle, false, true)
                    DeleteVehicle(thisVehicle)
                    activeRentalVehicle = nil
                    ESX.ShowNotification('~r~Your rental vehicle has expired and was returned.')
                end
            end)
        else
            ESX.ShowNotification('~r~You do not have enough cash to rent this vehicle!')
        end
    end, price)
    
    cb('ok')
end)

RegisterNUICallback('teleportCity', function(data, cb)
    local playerPed = PlayerPedId()
    
    -- Teleport to Legion Square
    DoScreenFadeOut(800)
    Wait(1000)
    
    SetEntityCoords(playerPed, 150.0, -1000.0, 30.0, false, false, false, true)
    SetEntityHeading(playerPed, 350.0)
    
    Wait(500)
    DoScreenFadeIn(800)
    
    ESX.ShowNotification('~g~Welcome to Legion Square (City Center)!')

    -- Close NUI
    menuOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = "close" })
    
    cb('ok')
end)

RegisterNetEvent('welcome_airport:claimSuccess', function()
    SendNUIMessage({
        action = "setClaimed"
    })
end)
