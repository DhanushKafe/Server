local IsChaosActive = false
local CurrentEffect = "NONE"
local droneActive = false
local droneCam = nil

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

-- Chaos Sync
RegisterNetEvent('streamer_tools:syncChaos')
AddEventHandler('streamer_tools:syncChaos', function(state)
    IsChaosActive = state
    if not IsChaosActive then
        ResetChaos()
    end
end)

function ResetChaos()
    CurrentEffect = "NONE"
    SetGravityLevel(0) -- Reset to default
    SetTimeScale(1.0)
    ClearTimecycleModifier()
    print("Chaos effects reset.")
end

-- Chaos Loop
Citizen.CreateThread(function()
    while true do
        if IsChaosActive then
            local effects = {"LOW_GRAVITY", "EXPLOSIVE_NEARBY", "FAST_TIME", "DRUNK_SCREEN", "RAIN_FIRE"}
            CurrentEffect = effects[math.random(#effects)]
            
            print("Current Chaos: " .. CurrentEffect)
            
            if CurrentEffect == "LOW_GRAVITY" then
                SetGravityLevel(1) -- Low
            elseif CurrentEffect == "FAST_TIME" then
                SetTimeScale(1.5)
            elseif CurrentEffect == "DRUNK_SCREEN" then
                SetTimecycleModifier("spectator5")
            end
            
            local timer = 10 -- Effect lasts 10 seconds
            while timer > 0 and IsChaosActive do
                if CurrentEffect == "EXPLOSIVE_NEARBY" then
                    local coords = GetEntityCoords(PlayerPedId())
                    local offset = vector3(math.random(-10, 10), math.random(-10, 10), 0)
                    AddExplosion(coords.x + offset.x, coords.y + offset.y, coords.z, 1, 0.5, true, false, 0.5)
                elseif CurrentEffect == "RAIN_FIRE" then
                    local coords = GetEntityCoords(PlayerPedId())
                    local offset = vector3(math.random(-20, 20), math.random(-20, 20), 20.0)
                    ShootSingleBulletBetweenCoords(coords.x + offset.x, coords.y + offset.y, coords.z + offset.z, coords.x + offset.x, coords.y + offset.y, coords.z, 0, true, GetHashKey("WEAPON_FIREWORK"), PlayerPedId(), true, true, 100.0)
                end
                
                Citizen.Wait(1000)
                timer = timer - 1
            end
            
            -- Cool down/Reset between mini-effects
            ResetChaos()
            Citizen.Wait(2000)
        else
            Citizen.Wait(1000)
        end
    end
end)

-- Drone System
RegisterCommand('drone', function()
    droneActive = not droneActive
    
    if droneActive then
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        droneCam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
        SetCamCoord(droneCam, coords.x, coords.y, coords.z + 5.0)
        SetCamRot(droneCam, -20.0, 0.0, GetEntityHeading(ped))
        RenderScriptCams(true, true, 1000, true, true)
        print("Drone mode activated.")
    else
        RenderScriptCams(false, true, 1000, true, true)
        DestroyCam(droneCam, true)
        droneCam = nil
        print("Drone mode deactivated.")
    end
end)

Citizen.CreateThread(function()
    while true do
        if droneActive and droneCam then
            local ped = PlayerPedId()
            local targetCoords = GetEntityCoords(ped)
            
            -- Smooth follow logic (Simple)
            local camCoords = GetCamCoord(droneCam)
            local newX = camCoords.x + (targetCoords.x - camCoords.x) * 0.05
            local newY = camCoords.y + (targetCoords.y - camCoords.y) * 0.05
            local newZ = camCoords.z + ((targetCoords.z + 4.0) - camCoords.z) * 0.05
            
            SetCamCoord(droneCam, newX, newY, newZ)
            PointCamAtEntity(droneCam, ped, 0.0, 0.0, 0.0, true)
            
            Citizen.Wait(0)
        else
            Citizen.Wait(500)
        end
    end
end)
