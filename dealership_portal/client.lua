local spawnedPeds = {}
local showroomOpen = false
local dealerOpen = false

local testDriveVehicle = nil
local isTestDriving = false
local originalCoords = nil
local activeDealership = nil -- Tracks active dealership session key

-- Helper: Draw 3D text floating UI
local function DrawText3D(coords, text)
    local onScreen, _x, _y = World3dToScreen2d(coords.x, coords.y, coords.z + 1.0)
    if onScreen then
        SetTextScale(0.35, 0.35)
        SetTextFont(4)
        SetTextProportional(1)
        SetTextColour(255, 255, 255, 215)
        SetTextEntry("STRING")
        SetTextCentre(1)
        AddTextComponentString(text)
        DrawText(_x, _y)
        local factor = (string.len(text)) / 370
        DrawRect(_x, _y + 0.0125, 0.015 + factor, 0.03, 11, 14, 28, 160)
    end
end

-- Spawn Showroom Salesman Peds for all three locations
CreateThread(function()
    for dealId, data in pairs(Config.Dealerships) do
        local pedConf = data.ped
        RequestModel(pedConf.model)
        while not HasModelLoaded(pedConf.model) do
            Wait(10)
        end
        
        local ped = CreatePed(4, pedConf.model, pedConf.coords.x, pedConf.coords.y, pedConf.coords.z, pedConf.heading, false, true)
        SetEntityHeading(ped, pedConf.heading)
        FreezeEntityPosition(ped, true)
        SetEntityInvincible(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
        spawnedPeds[dealId] = ped
    end
end)

-- Main distance checks and Key Press interactions (checked against all 3 dealerships)
CreateThread(function()
    while true do
        local wait = 500
        local plyPed = PlayerPedId()
        local plyCoords = GetEntityCoords(plyPed)
        
        if not isTestDriving then
            for dealId, data in pairs(Config.Dealerships) do
                -- Customer Showroom distance check
                local pedDist = #(plyCoords - data.ped.coords)
                if pedDist < 5.0 then
                    wait = 0
                    DrawText3D(data.ped.coords, data.ped.label)
                    if pedDist < 1.5 and IsControlJustReleased(0, 38) then -- [E] Key
                        activeDealership = dealId
                        OpenShowroomUI(dealId)
                    end
                end

                -- Dealer Operations Desk distance check (Secure role callback check)
                local deskDist = #(plyCoords - data.desk.coords)
                if deskDist < 5.0 then
                    wait = 0
                    DrawText3D(data.desk.coords, data.desk.label)
                    if deskDist < 1.5 and IsControlJustReleased(0, 38) then -- [E] Key
                        ESX.TriggerServerCallback('dealership_portal:checkDealerAccess', function(accessData)
                            if accessData.access then
                                activeDealership = dealId
                                OpenDealerUI(dealId, accessData.isBoss)
                            else
                                if accessData.isOffDuty then
                                    ESX.ShowNotification("~r~Access denied: Go on-duty first!")
                                else
                                    ESX.ShowNotification("~r~Access denied: authorized dealers only!")
                                end
                            end
                        end, dealId)
                    end
                end

                -- Locker/Duty toggle distance check
                if data.locker then
                    local lockerDist = #(plyCoords - data.locker.coords)
                    if lockerDist < 5.0 then
                        wait = 0
                        DrawText3D(data.locker.coords, data.locker.label)
                        if lockerDist < 1.5 and IsControlJustReleased(0, 38) then -- [E] Key
                            TriggerServerEvent('dealership_portal:toggleDuty', dealId)
                        end
                    end
                end
            end
        end
        
        Wait(wait)
    end
end)

function OpenShowroomUI(dealershipId)
    showroomOpen = true
    ESX.TriggerServerCallback('dealership_portal:getVehicles', function(vehicles)
        SendNUIMessage({
            action = "openShowroom",
            dealershipId = dealershipId,
            vehicles = vehicles
        })
        SetNuiFocus(true, true)
    end, dealershipId)
end

function OpenDealerUI(dealershipId, isBoss)
    dealerOpen = true
    ESX.TriggerServerCallback('dealership_portal:getDealerData', function(data)
        SendNUIMessage({
            action = "openDealer",
            dealershipId = dealershipId,
            vehicles = data.vehicles,
            stats = data.stats,
            ledger = data.ledger,
            isBoss = isBoss,
            colors = Config.Colors
        })
        SetNuiFocus(true, true)
    end, dealershipId)
end

-- Test Drive Timer execution loop
function StartTestDriveTimer(duration, returnCoords)
    CreateThread(function()
        local timeLeft = duration
        
        while isTestDriving and timeLeft > 0 do
            SendNUIMessage({
                action = "updateTestDriveHUD",
                visible = true,
                seconds = timeLeft
            })
            
            Wait(1000)
            timeLeft = timeLeft - 1
            
            -- Validation check: exited car or vehicle destroyed
            local playerPed = PlayerPedId()
            local currentVehicle = GetVehiclePedIsIn(playerPed, false)
            
            if currentVehicle ~= testDriveVehicle or not DoesEntityExist(testDriveVehicle) or GetEntityHealth(testDriveVehicle) <= 0 then
                break
            end
        end
        
        -- End of Test Drive session
        isTestDriving = false
        SendNUIMessage({
            action = "updateTestDriveHUD",
            visible = false
        })
        
        DoScreenFadeOut(500)
        while not IsScreenFadedOut() do Wait(10) end
        
        -- Despawn vehicle
        if DoesEntityExist(testDriveVehicle) then
            DeleteEntity(testDriveVehicle)
        end
        testDriveVehicle = nil
        
        -- Teleport player back to showroom coords
        local ped = PlayerPedId()
        SetEntityCoordsNoOffset(ped, returnCoords.x, returnCoords.y, returnCoords.z, false, false, false)
        
        Wait(500)
        DoScreenFadeIn(500)
        
        -- Reopen Customer Showroom UI automatically
        OpenShowroomUI(activeDealership)
    end)
end

-- Client listener to receive contract sales offer and trigger Payment Agreement UI
RegisterNetEvent('dealership_portal:receiveSalesOffer')
AddEventHandler('dealership_portal:receiveSalesOffer', function(offerData)
    -- Map selected color label for NUI screen
    local colorName = "Default"
    for i = 1, #Config.Colors do
        if Config.Colors[i].id == offerData.colorId then
            colorName = Config.Colors[i].label
            break
        end
    end
    offerData.colorLabel = colorName
    
    SendNUIMessage({
        action = "openPaymentOffer",
        offer = offerData
    })
    SetNuiFocus(true, true)
end)

-- Spawn Purchased Vehicle event
RegisterNetEvent('dealership_portal:spawnBoughtVehicle')
AddEventHandler('dealership_portal:spawnBoughtVehicle', function(model, plate, colorId, dealershipId)
    local hash = joaat(model)
    RequestModel(hash)
    while not HasModelLoaded(hash) do Wait(10) end
    
    -- Retrieve correct spawn coords for active dealership
    local dealConf = Config.Dealerships[dealershipId] or Config.Dealerships["sports"]
    local sp = dealConf.spawner.spawnCoords
    
    local vehicle = CreateVehicle(hash, sp.x, sp.y, sp.z, sp.w, true, true)
    SetEntityAsMissionEntity(vehicle, true, true)
    SetVehicleOnGroundProperly(vehicle)
    SetVehicleNumberPlateText(vehicle, plate)
    
    -- Paint the vehicle primary and secondary colors if custom color selected
    if colorId then
        SetVehicleColours(vehicle, tonumber(colorId), tonumber(colorId))
    end
    
    local ped = PlayerPedId()
    TaskWarpPedIntoVehicle(ped, vehicle, -1)
    SetModelAsNoLongerNeeded(hash)
    
    -- Sync full vehicle properties back to the database for esx_garage compatibility
    Wait(200)
    local vehicleProps = ESX.Game.GetVehicleProperties(vehicle)
    TriggerServerEvent('dealership_portal:updateVehicleProperties', plate, vehicleProps)
    
    ESX.ShowNotification("Congratulations! You purchased this vehicle.")
end)

-- NUI Callback handlers
RegisterNUICallback('closeShowroom', function(data, cb)
    SetNuiFocus(false, false)
    showroomOpen = false
    cb('ok')
end)

RegisterNUICallback('closeDealer', function(data, cb)
    SetNuiFocus(false, false)
    dealerOpen = false
    cb('ok')
end)

RegisterNUICallback('startTestDrive', function(data, cb)
    SetNuiFocus(false, false)
    showroomOpen = false
    cb('ok')
    
    local model = data.model
    local playerPed = PlayerPedId()
    originalCoords = GetEntityCoords(playerPed)
    
    -- Load vehicle model hash
    local hash = joaat(model)
    RequestModel(hash)
    while not HasModelLoaded(hash) do
        Wait(10)
    end
    
    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do Wait(10) end
    
    -- Spawn vehicle at the correct spawn point for active dealership
    local dealConf = Config.Dealerships[activeDealership]
    local sp = dealConf.spawner.spawnCoords
    
    testDriveVehicle = CreateVehicle(hash, sp.x, sp.y, sp.z, sp.w, true, false)
    SetEntityAsMissionEntity(testDriveVehicle, true, true)
    SetVehicleOnGroundProperly(testDriveVehicle)
    
    -- Warp player inside
    TaskWarpPedIntoVehicle(playerPed, testDriveVehicle, -1)
    SetVehicleFuelLevel(testDriveVehicle, 100.0)
    SetModelAsNoLongerNeeded(hash)
    
    DoScreenFadeIn(500)
    
    -- Start timer
    isTestDriving = true
    StartTestDriveTimer(dealConf.spawner.duration, dealConf.spawner.returnCoords)
end)

RegisterNUICallback('buyVehicle', function(data, cb)
    SetNuiFocus(false, false)
    showroomOpen = false
    cb('ok')
    
    TriggerServerEvent('dealership_portal:buyVehicle', activeDealership, data.model)
end)

RegisterNUICallback('spawnShowroomDemo', function(data, cb)
    SetNuiFocus(false, false)
    dealerOpen = false
    cb('ok')
    
    local model = data.model
    local hash = joaat(model)
    RequestModel(hash)
    while not HasModelLoaded(hash) do Wait(10) end
    
    -- Spawn demo inside showroom PDM (pulled from config)
    local dealConf = Config.Dealerships[activeDealership]
    local sp = dealConf.spawner.demoCoords
    
    local demoVehicle = CreateVehicle(hash, sp.x, sp.y, sp.z, sp.w, true, false)
    SetVehicleOnGroundProperly(demoVehicle)
    SetVehicleNumberPlateText(demoVehicle, "DEMO CAR")
    SetModelAsNoLongerNeeded(hash)
    
    ESX.ShowNotification("Showroom demo vehicle spawned on the floor.")
end)

RegisterNUICallback('updateVehiclePrice', function(data, cb)
    cb('ok')
    TriggerServerEvent('dealership_portal:updatePrice', activeDealership, data.model, data.price)
end)

-- Fetch active players within 10 meters of Dealer
RegisterNUICallback('getNearbyPlayers', function(data, cb)
    local coords = GetEntityCoords(PlayerPedId())
    local activePlayers = GetActivePlayers()
    local nearbyServerIds = {}
    
    for _, player in ipairs(activePlayers) do
        local ped = GetPlayerPed(player)
        local dist = #(coords - GetEntityCoords(ped))
        -- 10.0 meter radius. Ignore self player.
        if dist <= 10.0 and player ~= PlayerId() then
            table.insert(nearbyServerIds, GetPlayerServerId(player))
        end
    end
    
    -- lookup names on server
    ESX.TriggerServerCallback('dealership_portal:getNearbyPlayerNames', function(playersList)
        cb(playersList)
    end, nearbyServerIds)
end)

-- Send sales offer to target customer
RegisterNUICallback('submitSalesOffer', function(data, cb)
    SetNuiFocus(false, false)
    dealerOpen = false
    cb('ok')
    TriggerServerEvent('dealership_portal:sendSalesOffer', activeDealership, data.customerId, data.model, data.colorId, data.price)
end)

-- Customer accepts agreement
RegisterNUICallback('acceptSalesOffer', function(data, cb)
    SetNuiFocus(false, false)
    cb('ok')
    TriggerServerEvent('dealership_portal:processSalesOffer', data.offer, data.paymentMethod, data.signature)
end)

-- Customer declines agreement
RegisterNUICallback('declineSalesOffer', function(data, cb)
    SetNuiFocus(false, false)
    cb('ok')
    TriggerServerEvent('dealership_portal:denySalesOffer', data.offer)
end)

-- Trigger Boss management HR actions
RegisterNUICallback('triggerBossAction', function(data, cb)
    cb('ok')
    TriggerServerEvent('dealership_portal:bossAction', activeDealership, data.action, data.targetId)
end)

local displayVehicles = {}

-- Helper: Spawn display vehicles for a dealership
local function SpawnDisplayVehiclesForDealership(dealId, data)
    if not displayVehicles[dealId] then
        displayVehicles[dealId] = {}
        local positions = data.displayPositions
        local vehiclesList = data.vehicles
        
        if positions and vehiclesList then
            for i = 1, math.min(#positions, #vehiclesList) do
                local model = vehiclesList[i].model
                local pos = positions[i]
                
                local hash = joaat(model)
                RequestModel(hash)
                while not HasModelLoaded(hash) do Wait(10) end
                
                local vehicle = CreateVehicle(hash, pos.x, pos.y, pos.z, pos.w, false, false)
                SetEntityAsMissionEntity(vehicle, true, true)
                SetVehicleOnGroundProperly(vehicle)
                SetVehicleNumberPlateText(vehicle, "SHOWROOM")
                SetVehicleDoorsLocked(vehicle, 2) -- Locked
                FreezeEntityPosition(vehicle, true)
                SetEntityInvincible(vehicle, true)
                SetVehicleLights(vehicle, 0)
                SetVehicleEngineOn(vehicle, false, false, true)
                SetModelAsNoLongerNeeded(hash)
                
                table.insert(displayVehicles[dealId], vehicle)
            end
        end
    end
end

-- Helper: Clean up display vehicles for a dealership
local function CleanDisplayVehiclesForDealership(dealId)
    if displayVehicles[dealId] then
        for _, vehicle in ipairs(displayVehicles[dealId]) do
            if DoesEntityExist(vehicle) then
                DeleteEntity(vehicle)
            end
        end
        displayVehicles[dealId] = nil
    end
end

-- Spawn / Despawn loop based on distance
CreateThread(function()
    while true do
        local plyPed = PlayerPedId()
        local plyCoords = GetEntityCoords(plyPed)
        
        for dealId, data in pairs(Config.Dealerships) do
            local dist = #(plyCoords - data.ped.coords)
            if dist < 60.0 then
                SpawnDisplayVehiclesForDealership(dealId, data)
            else
                CleanDisplayVehiclesForDealership(dealId)
            end
        end
        
        Wait(2000)
    end
end)

-- Clean up on resource stop
AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        for dealId, _ in pairs(displayVehicles) do
            CleanDisplayVehiclesForDealership(dealId)
        end
    end
end)
