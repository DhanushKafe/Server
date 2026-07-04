-- Auto Drive to Waypoint Script

local originalRegisterCommand = RegisterCommand
RegisterCommand = function(name, cb, flag)
    originalRegisterCommand(name, function(source, args, raw)
        local ESX = exports["es_extended"]:getSharedObject()
        if ESX then
            ESX.TriggerServerCallback('helper:isAdmin', function(isAdmin)
                if isAdmin then
                    cb(source, args, raw)
                else
                    TriggerEvent('chat:addMessage', {
                        color = {255, 0, 0},
                        multiline = true,
                        args = {"System", "You do not have permission to use the /" .. name .. " command."}
                    })
                end
            end)
        else
            cb(source, args, raw)
        end
    end, flag)
end

local autoDriving = false
local currentDriveTarget = nil

RegisterCommand('autodrive', function(source, args, rawCommand)
    local playerPed = PlayerPedId()
    
    if not IsPedInAnyVehicle(playerPed, false) then
        TriggerEvent('chat:addMessage', {
            color = {255, 0, 0},
            multiline = true,
            args = {"System", "You must be in a vehicle to use auto drive."}
        })
        return
    end

    local vehicle = GetVehiclePedIsIn(playerPed, false)
    
    -- Check if a waypoint is set. 8 is the blip ID for the standard waypoint.
    local waypoint = GetFirstBlipInfoId(8)
    if DoesBlipExist(waypoint) then
        local waypointCoords = GetBlipInfoIdCoord(waypoint)
        
        local inputSpeed = 80.0
        if args and args[1] then
            local cleanedInput = args[1]:gsub("[^%d%.]", "")
            inputSpeed = tonumber(cleanedInput) or 80.0
        end
        
        -- Convert user input (likely km/h) to m/s
        local targetSpeedMS = inputSpeed / 3.6
        -- If they set a very high value (like 200+), they might already be thinking in m/s or just want maximum.
        if inputSpeed > 200 then targetSpeedMS = inputSpeed / 2.0 end 

        TriggerEvent('chat:addMessage', {
            color = {0, 255, 0},
            multiline = true,
            args = {"System", string.format("Auto drive engaged. Use W/S to manually adjust speed. Initial: %.1f km/h.", inputSpeed)}
        })
        
        -- Stop any existing auto-drive
        autoDriving = false
        Wait(100)
        
        autoDriving = true
        currentDriveTarget = waypointCoords
        
        -- 2883621: Fast but avoids traffic normally (smooth)
        local drivingStyle = 2883621
        
        -- Start the driving task ONCE.
        ClearPedTasks(playerPed)
        TaskVehicleDriveToCoordLongrange(playerPed, vehicle, waypointCoords.x, waypointCoords.y, waypointCoords.z, targetSpeedMS, drivingStyle, 10.0)
        
        -- Loop to handle manual speed overrides
        CreateThread(function()
            local thisTarget = waypointCoords
            while autoDriving and currentDriveTarget == thisTarget do
                Wait(0) -- Need 0 for smooth control polling
                
                local playerPed = PlayerPedId()
                local vehicle = GetVehiclePedIsIn(playerPed, false)
                
                -- Check if still in vehicle
                if not vehicle or vehicle == 0 or not IsPedInAnyVehicle(playerPed, false) then
                    autoDriving = false
                    TriggerEvent('chat:addMessage', {
                        color = {255, 0, 0},
                        args = {"System", "Auto drive canceled (vehicle exited)."}
                    })
                    break
                end

                -- Manual Speed Control (W = 71 Accelerate, S = 72 Brake)
                if IsControlPressed(0, 71) then
                    targetSpeedMS = math.min(targetSpeedMS + 0.2, 100.0)
                    SetDriveTaskCruiseSpeed(playerPed, targetSpeedMS)
                    SetDriveTaskMaxCruiseSpeed(playerPed, targetSpeedMS)
                elseif IsControlPressed(0, 72) then
                    targetSpeedMS = math.max(targetSpeedMS - 0.4, 0.0)
                    SetDriveTaskCruiseSpeed(playerPed, targetSpeedMS)
                    SetDriveTaskMaxCruiseSpeed(playerPed, targetSpeedMS)
                end
                
                -- Check distance to waypoint
                local currentCoords = GetEntityCoords(playerPed)
                local distance = #(currentCoords - waypointCoords)
                
                if distance < 30.0 then
                    autoDriving = false
                    ClearPedTasks(playerPed)
                    -- Hard brake on arrival
                    TaskVehicleTempAction(playerPed, vehicle, 27, 4000)
                    TriggerEvent('chat:addMessage', {
                        color = {0, 255, 0},
                        args = {"System", "Arrived at destination."}
                    })
                    break
                end
            end
        end)
    else
        TriggerEvent('chat:addMessage', {
            color = {255, 0, 0},
            multiline = true,
            args = {"System", "No waypoint set. Please place a waypoint on the map first."}
        })
    end
end, false)

RegisterCommand('drive', function(source, args, rawCommand)
    local playerPed = PlayerPedId()
    
    if not IsPedInAnyVehicle(playerPed, false) then
        TriggerEvent('chat:addMessage', {
            color = {255, 0, 0},
            multiline = true,
            args = {"System", "You must be in a vehicle to use drive."}
        })
        return
    end

    local vehicle = GetVehiclePedIsIn(playerPed, false)
    
    if autoDriving then
        autoDriving = false
        ClearPedTasks(playerPed)
        if vehicle ~= 0 then
            SetEntityInvincible(vehicle, false)
        end
        TriggerEvent('chat:addMessage', {
            color = {255, 0, 0},
            multiline = true,
            args = {"System", "Auto drive disabled."}
        })
        return
    end

    local inputSpeed = 60.0
    if args and args[1] then
        local cleanedInput = args[1]:gsub("[^%d%.]", "")
        inputSpeed = tonumber(cleanedInput) or 60.0
    end
    
    local targetSpeedMS = inputSpeed / 3.6
    
    TriggerEvent('chat:addMessage', {
        color = {0, 255, 0},
        multiline = true,
        args = {"System", string.format("Wander mode enabled at %.1f km/h. Use W/S to manually adjust speed.", inputSpeed)}
    })
    
    autoDriving = true
    
    -- Smooth driving
    local drivingStyle = 2883621
    
    ClearPedTasks(playerPed)
    TaskVehicleDriveWander(playerPed, vehicle, targetSpeedMS, drivingStyle)
    
    CreateThread(function()
        while autoDriving do
            Wait(0)
            local playerPed = PlayerPedId()
            local vehicle = GetVehiclePedIsIn(playerPed, false)
            
            if not vehicle or vehicle == 0 or not IsPedInAnyVehicle(playerPed, false) then
                autoDriving = false
                break
            end

            -- Manual Speed Control (W = 71 Accelerate, S = 72 Brake)
            if IsControlPressed(0, 71) then
                targetSpeedMS = math.min(targetSpeedMS + 0.2, 100.0)
                SetDriveTaskCruiseSpeed(playerPed, targetSpeedMS)
                SetDriveTaskMaxCruiseSpeed(playerPed, targetSpeedMS)
            elseif IsControlPressed(0, 72) then
                targetSpeedMS = math.max(targetSpeedMS - 0.4, 0.0)
                SetDriveTaskCruiseSpeed(playerPed, targetSpeedMS)
                SetDriveTaskMaxCruiseSpeed(playerPed, targetSpeedMS)
            end
        end
    end)
end, false)

RegisterCommand('autodrivewall', function(source, args, rawCommand)
    local playerPed = PlayerPedId()
    
    if not IsPedInAnyVehicle(playerPed, false) then
        TriggerEvent('chat:addMessage', { color = {255, 0, 0}, args = {"System", "You must be in a vehicle."} })
        return
    end

    -- Check if superpowers resource is running and if fireman is active
    if GetResourceState("superpowers") == "started" then
        if not exports.superpowers:IsFiremanActive() then
            TriggerEvent('chat:addMessage', { color = {255, 0, 0}, args = {"System", "You must be in FIREMAN mode to use wall travel!"} })
            return
        end
    else
        TriggerEvent('chat:addMessage', { color = {255, 0, 0}, args = {"System", "Superpowers script not found."} })
        return
    end

    local vehicle = GetVehiclePedIsIn(playerPed, false)
    local waypoint = GetFirstBlipInfoId(8)
    
    if DoesBlipExist(waypoint) then
        local waypointCoords = GetBlipInfoIdCoord(waypoint)
        
        local inputSpeed = 150.0
        if args and args[1] then
            local cleanedInput = args[1]:gsub("[^%d%.]", "")
            inputSpeed = tonumber(cleanedInput) or 150.0
        end
        
        local targetSpeedMS = inputSpeed / 3.6
        if inputSpeed > 300 then targetSpeedMS = inputSpeed / 2.0 end 

        TriggerEvent('chat:addMessage', {
            color = {255, 100, 0},
            multiline = true,
            args = {"System", string.format("WALL TRAVEL ENGAGED AT %.1f km/h. GHOST RIDING THROUGH BUILDINGS.", inputSpeed)}
        })
        
        autoDriving = false
        Wait(100)
        
        autoDriving = true
        currentDriveTarget = waypointCoords
        
        -- Instead of clearing tasks (which puts the driver to sleep), 
        -- give them a task to drive nowhere so the physics engine keeps the vehicle 'awake'
        TaskVehicleDriveWander(playerPed, vehicle, 10.0, 786603)
        
        -- Start Wall Travel Loop
        CreateThread(function()
            local thisTarget = waypointCoords
            
            -- Ghost state setup
            SetEntityCollision(vehicle, true, true) -- Re-enable collision so we can ride ON the walls!
            SetEntityInvincible(vehicle, true)
            SetVehicleGravity(vehicle, false) -- Disable standard gravity so we can stick to walls
            SetEntityHasGravity(playerPed, false)
            
            while autoDriving and currentDriveTarget == thisTarget do
                Wait(0) 
                
                local playerPed = PlayerPedId()
                local veh = GetVehiclePedIsIn(playerPed, false)
                
                if not veh or veh == 0 or not IsPedInAnyVehicle(playerPed, false) then
                    autoDriving = false
                    break
                end
                
                -- Verify fireman is still active
                if GetResourceState("superpowers") == "started" then
                    if not exports.superpowers:IsFiremanActive() then
                        TriggerEvent('chat:addMessage', { color = {255, 0, 0}, args = {"System", "Fireman mode lost! Dropping from wall travel."} })
                        autoDriving = false
                        break
                    end
                end

                local currentCoords = GetEntityCoords(veh)
                local fw = GetEntityForwardVector(veh)
                local up = GetEntityUpVector(veh)
                local right = GetEntityRightVector(veh)
                
                local targetPoint = vector3(waypointCoords.x, waypointCoords.y, math.max(waypointCoords.z, currentCoords.z))
                local distance = #(currentCoords - targetPoint)
                local distance2D = #(vector2(currentCoords.x, currentCoords.y) - vector2(waypointCoords.x, waypointCoords.y))
                
                if distance2D < 15.0 then
                    autoDriving = false
                    TriggerEvent('chat:addMessage', { color = {255, 100, 0}, args = {"System", "Arrived."} })
                    break
                end
                
                -- 1. Wall Raycasts (Look below and in front of car)
                local downRay = StartShapeTestRay(
                    currentCoords.x, currentCoords.y, currentCoords.z, 
                    currentCoords.x - up.x * 5.0, currentCoords.y - up.y * 5.0, currentCoords.z - up.z * 5.0, 
                    1, veh, 0)
                local _, hitDown, _, normalDown, _ = GetShapeTestResult(downRay)

                local forwardRay = StartShapeTestRay(
                    currentCoords.x, currentCoords.y, currentCoords.z, 
                    currentCoords.x + fw.x * 4.0, currentCoords.y + fw.y * 4.0, currentCoords.z + fw.z * 4.0, 
                    1, veh, 0)
                local _, hitFwd, _, normalFwd, _ = GetShapeTestResult(forwardRay)
                
                local isHitDown = (hitDown == 1 or hitDown == true)
                local isHitFwd = (hitFwd == 1 or hitFwd == true)

                -- 2. "Sticky" gravity - Apply local force downward to keep wheels on surface
                ApplyForceToEntity(veh, 1, 0.0, 0.0, -35.0, 0.0, 0.0, 0.0, 0, true, true, true, false, true)

                -- 3. Pitch control to climb walls or level out
                local pitchForce = 0.0
                if isHitFwd and normalFwd.z < 0.7 then 
                    -- Hitting a wall in front, pitch up aggressively to climb it
                    pitchForce = 35.0
                elseif not isHitDown and not isHitFwd then
                    -- In air, falling off a roof, pitch down to land
                    pitchForce = -25.0
                end
                
                -- Apply Pitch Torque (Push up/down on the front end)
                if pitchForce ~= 0.0 then
                    ApplyForceToEntity(veh, 1, 0.0, 0.0, pitchForce, 0.0, 3.0, 0.0, 0, true, true, true, false, true)
                end

                -- 4. Steer towards Waypoint (Local Yaw)
                local dirToTarget = targetPoint - currentCoords
                local normDir = dirToTarget / distance
                -- Project target direction onto car's left/right vector
                local rightDot = (normDir.x * right.x) + (normDir.y * right.y) + (normDir.z * right.z)
                
                -- Apply Yaw Torque (Steer left/right at the front end)
                local steerForce = rightDot * 15.0
                ApplyForceToEntity(veh, 1, steerForce, 0.0, 0.0, 0.0, 3.0, 0.0, 0, true, true, true, false, true)

                -- 5. Roll and Pitch alignment (Keep car aligned to surface normal)
                if isHitDown then
                    -- Calculate if the car is leaning off the surface normal
                    local rightDotNormal = (right.x * normalDown.x) + (right.y * normalDown.y) + (right.z * normalDown.z)
                    -- Apply force to right/left side to twist car flat against surface
                    ApplyForceToEntity(veh, 1, 0.0, 0.0, rightDotNormal * -25.0, 1.5, 0.0, 0.0, 0, true, true, true, false, true)
                    
                    if pitchForce == 0.0 then
                        -- Maintain pitch alignment with the surface below us
                        local fwdDotNormal = (fw.x * normalDown.x) + (fw.y * normalDown.y) + (fw.z * normalDown.z)
                        ApplyForceToEntity(veh, 1, 0.0, 0.0, fwdDotNormal * -25.0, 0.0, 2.5, 0.0, 0, true, true, true, false, true)
                    end
                end

                -- 6. Forward Speed (Constant drive)
                SetVehicleForwardSpeed(veh, targetSpeedMS)
                SetVehicleEngineOn(veh, true, true, false)
                
                -- Ghost riding visuals
                if GetGameTimer() % 50 < 30 then
                    UseParticleFxAssetNextCall("core")
                    StartNetworkedParticleFxNonLoopedAtCoord("exp_grd_fire", currentCoords.x, currentCoords.y, currentCoords.z - 0.5, 0, 0, 0, 1.5, false, false, false)
                end
            end
            
            -- Cleanup Ghost state
            if DoesEntityExist(vehicle) then
                SetVehicleGravity(vehicle, true)
                SetEntityHasGravity(playerPed, true)
                SetEntityInvincible(vehicle, false)
                SetEntityRotation(vehicle, 0.0, 0.0, GetEntityHeading(vehicle), 2, true) -- Level out car
                SetEntityVelocity(vehicle, 0.0, 0.0, -10.0) -- Drop it safely
            end
        end)
    else
        TriggerEvent('chat:addMessage', { color = {255, 0, 0}, args = {"System", "No waypoint set."} })
    end
end, false)

local escortVehicles = {}
local escortPeds = {}
local escortingActive = false

-- Function to handle starting the escort convoy
local function StartEscortConvoy(targetVehicle)
    local playerPed = PlayerPedId()
    TriggerEvent('chat:addMessage', { color = {255, 153, 0}, args = {"Escort", "Preparing to spawn " .. (targetVehicle and "Campaign" or "Standard") .. " convoy..."} })
    
    if escortingActive then
        TriggerEvent('chat:addMessage', { color = {255, 0, 0}, args = {"System", "Escort already active."} })
        return
    end

    local playerVeh = targetVehicle
    if playerVeh == 0 or not DoesEntityExist(playerVeh) then
        playerVeh = GetVehiclePedIsIn(playerPed, false)
        if playerVeh == 0 or not DoesEntityExist(playerVeh) then
            playerVeh = GetEntityAttachedTo(playerPed)
        end
        if playerVeh == 0 or not DoesEntityExist(playerVeh) then
            playerVeh = GetClosestVehicle(GetEntityCoords(playerPed), 5.0, 0, 70)
        end
    end

    if playerVeh == 0 or not DoesEntityExist(playerVeh) then
        print("[Escort] Failed to find target vehicle for convoy.")
        return
    end

    local playerHeading = GetEntityHeading(playerPed)
    local vehicleCount = 36
    local vehicleModels = {
        "granger", "cavalcade", "xls", "baller", "insurgent", 
        "dubsta", "patriot", "landstalker2", "gresley", "mesa3",
        "dubsta2", "huntley", "roccoto", "seminole", "castigator",
        "polmav", "frogger", "buzzard2", "maverick", "swift" -- More helis
    }
    local pedModel = `s_m_m_chemsec_01`
    
    -- Load models safely
    for _, modelName in ipairs(vehicleModels) do
        local model = joaat(modelName)
        if IsModelInCdimage(model) then
            RequestModel(model)
            local timeout = 0
            while not HasModelLoaded(model) and timeout < 50 do Wait(10); timeout = timeout + 1 end
        end
    end
    RequestModel(pedModel)
    while not HasModelLoaded(pedModel) do Wait(10) end
    
    escortingActive = true
    TriggerEvent('chat:addMessage', { color = {0, 255, 0}, args = {"System", "Massive Air & Land Escort activated."} })
    
    -- Pool once for optimization
    local campaignPeds = {}
    if DecorIsRegisteredAsType("IsCampaignPed", 2) then
        local allPeds = GetGamePool('CPed')
        for _, p in ipairs(allPeds) do
            if DoesEntityExist(p) and DecorGetBool(p, "IsCampaignPed") then
                table.insert(campaignPeds, p)
            end
        end
    end

    for i = 1, vehicleCount do
        local side = (i % 2 == 0) and 1 or -1
        local row = math.floor((i - 1) / 2) + 1
        -- Tight columns directly behind the van
        local offsetX = 3.0 * side 
        local offsetY = -12.0 - (row * 7.5)
        
        local spawnPos = GetOffsetFromEntityInWorldCoords(playerVeh, offsetX, offsetY, 0.0)
        local modelName = vehicleModels[(i % #vehicleModels) + 1]
        local model = joaat(modelName)
        
        -- Fallback if model failed to load
        if not HasModelLoaded(model) then model = joaat("granger") RequestModel(model) while not HasModelLoaded(model) do Wait(0) end end
        
        local isHeli = IsThisModelAHeli(model)
        local zOffset = isHeli and (20.0 + (row * 5.0)) or 0.0 -- Space out helis by height
        
        local veh = CreateVehicle(model, spawnPos.x, spawnPos.y, spawnPos.z + zOffset, playerHeading, true, false)
        local ped = CreatePedInsideVehicle(veh, 26, pedModel, -1, true, false)
        
        for _, p in ipairs(campaignPeds) do
            if DoesEntityExist(p) then SetEntityNoCollisionEntity(p, veh, true) end
        end

        SetVehicleColours(veh, 27, 88)
        SetVehicleExtraColours(veh, 27, 27)
        SetVehicleWindowTint(veh, 1)
        SetVehicleStrong(veh, true)
        SetEntityInvincible(veh, true)
        SetEntityInvincible(ped, true)
        
        if isHeli then
            SetHeliBladesFullSpeed(veh)
            TaskHeliMission(ped, veh, playerVeh, -1, 0, 0, 0, 23, 20.0, 10.0, -1.0, 30, 30, 5.0, 0)
        else
            -- Peaceful Driver Attributes
            SetBlockingOfNonTemporaryEvents(ped, true)
            SetPedCombatAttributes(ped, 1, false) -- Disable shooting
            SetPedCombatAttributes(ped, 2, false)
            SetPedCombatAttributes(ped, 17, true) -- Flee
            SetPedCanRagdoll(ped, false)
            
            -- Very Safe Driving Style (786603 = Traffic aware, stops at lights, no collisions)
            TaskVehicleEscort(ped, veh, playerVeh, -1, 40.0, 786603, 10.0, 0, 20.0)
        end
        
        table.insert(escortVehicles, veh)
        table.insert(escortPeds, ped)
        if i % 5 == 0 then Wait(0) end -- Minimal wait for stability
    end
    
    CreateThread(function()
        while escortingActive do
            Wait(5000)
            local playerPed = PlayerPedId()
            if not DoesEntityExist(playerVeh) or IsEntityDead(playerPed) then
                ExecuteCommand("stopescort")
                break
            end
            for i, ped in ipairs(escortPeds) do
                local veh = escortVehicles[i]
                if DoesEntityExist(ped) and DoesEntityExist(veh) then
                    if IsThisModelAHeli(GetEntityModel(veh)) then
                        TaskHeliMission(ped, veh, playerVeh, -1, 0, 0, 0, 23, 20.0, 10.0, -1.0, 30, 30, 5.0, 0)
                    else
                        TaskVehicleEscort(ped, veh, playerVeh, -1, 40.0, 786603, 10.0, 0, 20.0)
                    end
                end
            end
        end
    end)
end

-- Event to trigger from other scripts
RegisterNetEvent('autodrive:startEscort', function(targetVehicle)
    StartEscortConvoy(targetVehicle)
end)

RegisterCommand('escort', function(source, args, rawCommand)
    StartEscortConvoy(nil)
end, false)

RegisterCommand('stopescort', function()
    escortingActive = false
    TriggerEvent('chat:addMessage', { color = {255, 0, 0}, args = {"System", "Escort dismissed."} })
    
    for i, veh in ipairs(escortVehicles) do
        if DoesEntityExist(veh) then
            DeleteVehicle(veh)
        end
    end
    for _, ped in ipairs(escortPeds) do
        if DoesEntityExist(ped) then
            DeletePed(ped)
        end
    end
    
    escortVehicles = {}
    escortPeds = {}
end, false)

RegisterCommand('stopdrive', function()
    local playerPed = PlayerPedId()
    if autoDriving then
        autoDriving = false
        ClearPedTasks(playerPed)
        local vehicle = GetVehiclePedIsIn(playerPed, false)
        if vehicle ~= 0 then
            SetEntityInvincible(vehicle, false)
            SetVehicleBurnout(vehicle, false)
        end
        TriggerEvent('chat:addMessage', {
            color = {0, 255, 0},
            multiline = true,
            args = {"System", "Auto drive stopped."}
        })
    else
        TriggerEvent('chat:addMessage', {
            color = {255, 0, 0},
            multiline = true,
            args = {"System", "You are not currently auto driving."}
        })
    end
end, false)

