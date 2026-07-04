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

local powers = {
    speed = false,
    fly = false,
    thunder = false,
    lasers = false,
    water = false,
    pyro = false,
    undead = false,
    blackhole = false,
    freeze = false,
    telek = false,
    ghost = false,
    meteor = false,
    shield = false,
    magneto = false,
    titan = "normal", -- normal, giant, ant
    earth = false,
    pulse = false,
    hulk = false,
    fireman = false,
    autokiller = false,
    bodyguard = false
}
local spawnedBodyguards = {}
local lastGuardTaskUpdate = 0
local bodyguardRelationshipGroup = nil
local bikiniModels = {
    "a_f_y_beach_01",
    "a_f_y_beach_02",
    "a_f_y_bevhills_02",
    "a_f_y_bevhills_04",
    "a_f_y_fitness_01",
    "a_f_y_fitness_02",
    "a_f_y_hippie_01",
    "a_f_y_juggalo_01",
    "a_f_y_skater_01",
    "a_f_y_vinewood_01"
}
local laserSoundId = nil
local isHulkJumping = false
local jumpTimer = 0

exports('IsFiremanActive', function()
    return powers.fireman
end)

-- 1. Speed Force
RegisterCommand('speed', function()
    powers.speed = not powers.speed
    local msg = powers.speed and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Speed Force: ' .. msg } })
    
    if powers.speed then
        SetRunSprintMultiplierForPlayer(PlayerId(), 1.49)
    else
        SetRunSprintMultiplierForPlayer(PlayerId(), 1.0)
    end
    SyncUI()
end, false)

-- 2. Flight
RegisterCommand('fly', function()
    powers.fly = not powers.fly
    local msg = powers.fly and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Flight Mode: ' .. msg } })
    
    if not powers.fly then
        local ped = PlayerPedId()
        SetEntityInvincible(ped, false)
        ResetEntityAlpha(ped)
    end
    SyncUI()
end, false)

-- 3. Thunder God
RegisterCommand('thunder', function()
    powers.thunder = not powers.thunder
    local msg = powers.thunder and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Thunder God: ' .. msg } })
    
    if powers.thunder then
        print("Thunder power enabled")
    end
    SyncUI()
end, false)

-- 4. Laser Eyes
RegisterCommand('lasers', function()
    powers.lasers = not powers.lasers
    local msg = powers.lasers and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Laser Eyes: ' .. msg } })
    SyncUI()
end, false)

-- 5. Hydro King (Water Power)
RegisterCommand('water', function()
    powers.water = not powers.water
    local msg = powers.water and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Hydro King: ' .. msg } })
    
    if not powers.water then
        SetSwimMultiplierForPlayer(PlayerId(), 1.0)
    end
    SyncUI()
end, false)

-- 6. Human Torch
RegisterCommand('pyro', function()
    powers.pyro = not powers.pyro
    local msg = powers.pyro and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Human Torch: ' .. msg } })
    if powers.pyro then SetEntityInvincible(PlayerPedId(), true) end
    SyncUI()
end, false)

-- 7. Necromancy
RegisterCommand('undead', function()
    powers.undead = not powers.undead
    local msg = powers.undead and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Necromancy: ' .. msg } })
    SyncUI()
end, false)

-- 8. Gravity Well (Black Hole)
RegisterCommand('blackhole', function()
    powers.blackhole = not powers.blackhole
    local msg = powers.blackhole and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Gravity Well: ' .. msg } })
    SyncUI()
end, false)

-- 9. Blink (Forward Teleport)
RegisterCommand('blink', function()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local fw = GetEntityForwardVector(ped)
    local newPos = coords + (fw * 15.0)
    
    SetEntityCoords(ped, newPos.x, newPos.y, newPos.z, false, false, false, true)
    print("Blinked!")
end, false)

-- 11. Time Stop
RegisterCommand('freeze', function()
    powers.freeze = not powers.freeze
    local msg = powers.freeze and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Time Stop: ' .. msg } })
    
    if not powers.freeze then
        -- Unfreeze nearby entities when disabling
        local peds = GetGamePool("CPed")
        for _, p in ipairs(peds) do FreezeEntityPosition(p, false) end
        local vehs = GetGamePool("CVehicle")
        for _, v in ipairs(vehs) do FreezeEntityPosition(v, false) end
    end
    SyncUI()
end, false)

-- 12. Telekinesis
RegisterCommand('telek', function()
    powers.telek = not powers.telek
    local msg = powers.telek and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Telekinesis: ' .. msg } })
    SyncUI()
end, false)

-- 10. Menu Logic (Toggle with =)
local uiOpen = false
RegisterCommand('menu', function()
    local ped = PlayerPedId()
    print("DEBUG: /menu command triggered")
    
    local inVeh = IsPedInAnyVehicle(ped, false)
    local inAir = IsEntityInAir(ped)
    
    print("DEBUG: InVehicle: " .. tostring(inVeh) .. " | InAir: " .. tostring(inAir))

    if not inVeh and not inAir then
        uiOpen = not uiOpen
        if uiOpen then
            TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Step 1: Focus ON' } })
            SetNuiFocus(true, true)
            Citizen.Wait(100)
            TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Step 2: Sending Message' } })
            SendNUIMessage({ type = 'show', powers = powers })
        else
            uiOpen = false
            SetNuiFocus(false, false)
            SendNUIMessage({ type = 'hide' })
        end
    else
        TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', '^1ERROR: Ground only! (Veh: '..tostring(inVeh)..', Air: '..tostring(inAir)..')' } })
    end
end, false)

-- DEBUG COMMAND: Force Open UI
RegisterCommand('uifix', function()
    print("DEBUG: Force opening UI...")
    SetNuiFocus(true, true)
    SendNUIMessage({ type = 'show', powers = powers })
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', '^2Forced UI open! Check screen.' } })
end, false)

-- 13. Ghost Mode (Invisibility)
RegisterCommand('ghost', function()
    powers.ghost = not powers.ghost
    local msg = powers.ghost and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Ghost Mode: ' .. msg } })
    
    local ped = PlayerPedId()
    if powers.ghost then
        SetEntityVisible(ped, false, false)
        SetEntityAlpha(ped, 100, false)
    else
        SetEntityVisible(ped, true, false)
        ResetEntityAlpha(ped)
    end
    SyncUI()
end, false)

-- 17. Size Manipulation (Titan Mode)
RegisterCommand('titan', function()
    local ped = PlayerPedId()
    if powers.titan == "normal" then
        powers.titan = "giant"
        if SetPedScale then SetPedScale(ped, 2.5) else Citizen.InvokeNative(0x25E357ae, ped, 2.5) end
        TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Titan Mode: ^2GIANT' } })
    elseif powers.titan == "giant" then
        powers.titan = "ant"
        if SetPedScale then SetPedScale(ped, 0.2) else Citizen.InvokeNative(0x25E357ae, ped, 0.2) end
        TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Titan Mode: ^4ANT' } })
    else
        powers.titan = "normal"
        if SetPedScale then SetPedScale(ped, 1.0) else Citizen.InvokeNative(0x25E357ae, ped, 1.0) end
        TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Titan Mode: ^1NORMAL' } })
    end
    SyncUI()
end, false)

-- 18. Earth Bending
RegisterCommand('earth', function()
    powers.earth = not powers.earth
    local msg = powers.earth and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Earth Bending: ' .. msg } })
    SyncUI()
end, false)

-- 19. Gravity Pulse
RegisterCommand('pulse', function()
    powers.pulse = not powers.pulse
    local msg = powers.pulse and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Gravity Pulse: ' .. msg } })
    SyncUI()
end, false)

-- 20. Invincibility (Never Die)
RegisterCommand('invincible', function()
    powers.invincible = not powers.invincible
    local msg = powers.invincible and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Invincibility: ' .. msg } })
    
    local ped = PlayerPedId()
    if not powers.invincible then
        SetEntityInvincible(ped, false)
    end
    SyncUI()
end, false)

-- 14. Meteor Strike
RegisterCommand('meteor', function()
    powers.meteor = not powers.meteor
    local msg = powers.meteor and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Meteor Strike: ' .. msg } })
    SyncUI()
end, false)

-- 15. Force Field
RegisterCommand('shield', function()
    powers.shield = not powers.shield
    local msg = powers.shield and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Force Field: ' .. msg } })
    SyncUI()
end, false)

-- 16. Magneto Mode
RegisterCommand('magneto', function()
    powers.magneto = not powers.magneto
    local msg = powers.magneto and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Magneto Mode: ' .. msg } })
    SyncUI()
end, false)

-- 21. Hulk Mode
RegisterCommand('hulk', function()
    powers.hulk = not powers.hulk
    local msg = powers.hulk and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Hulk Mode: ' .. msg } })
    
    local ped = PlayerPedId()
    if powers.hulk then
        if SetPedScale then SetPedScale(ped, 1.25) else Citizen.InvokeNative(0x25E357ae, ped, 1.25) end
        SetEntityHealth(ped, 1000)
    else
        if SetPedScale then SetPedScale(ped, 1.0) else Citizen.InvokeNative(0x25E357ae, ped, 1.0) end
        SetEntityHealth(ped, 200)
    end

    -- State changes are now handled in the main loop with a delay for better reliability

    SyncUI()
end, false)

local firemanEffects = {}
local firemanWheels = {}
local lastHulkState = false
local firemanRefreshTimer = 0 -- Timer to allow model scaling to complete

-- 23. Fireman
RegisterCommand('fireman', function()
    powers.fireman = not powers.fireman
    local msg = powers.fireman and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Fireman: ' .. msg } })
    
    local ped = PlayerPedId()
    if powers.fireman then
        SetEntityInvincible(ped, true)
        SetPedCanRagdoll(ped, false)
    else
        StopEntityFire(ped)
        SetEntityHealth(ped, 200)
        ClearPedTasksImmediately(ped)
        
        -- Cleanup Particle Effects
        for _, fx in ipairs(firemanEffects) do StopParticleFxLooped(fx, 0) end
        firemanEffects = {}
        for _, fx in ipairs(firemanWheels) do StopParticleFxLooped(fx, 0) end
        firemanWheels = {}

        -- Short buffer before removing invincibility to prevent instant death from lingering fire
        Citizen.CreateThread(function()
            Citizen.Wait(1000)
            if not powers.fireman then -- Double check it hasn't been re-enabled
                SetEntityInvincible(ped, false)
                SetPedCanRagdoll(ped, true)
                print("Fireman: Safety buffer expired, invincibility removed.")
            end
        end)
    end
    SyncUI()
end, false)

-- 24. Auto Killer AI
RegisterCommand('autokiller', function()
    powers.autokiller = not powers.autokiller
    local msg = powers.autokiller and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Auto Killer AI: ' .. msg } })
    SyncUI()
end, false)

-- 25. Bikini Bodyguards
RegisterCommand('bodyguard', function()
    powers.bodyguard = not powers.bodyguard
    local msg = powers.bodyguard and "^2ENABLED" or "^1DISABLED"
    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', 'Bikini Bodyguards: ' .. msg } })
    
    local playerPed = PlayerPedId()
    
    if powers.bodyguard then
        local pCoords = GetEntityCoords(playerPed)
        
        -- Use standard groups to prevent backfire
        local playerGroup = GetHashKey("PLAYER")
        SetPedRelationshipGroupHash(playerPed, playerGroup)
        
        if not bodyguardRelationshipGroup then
            local _, hash = AddRelationshipGroup("POWERS_BODYGUARDS")
            bodyguardRelationshipGroup = hash
        end
        
        -- Relationships (0: Respect, 5: Hate)
        SetRelationshipBetweenGroups(0, bodyguardRelationshipGroup, playerGroup)
        SetRelationshipBetweenGroups(0, playerGroup, bodyguardRelationshipGroup)
        SetRelationshipBetweenGroups(0, bodyguardRelationshipGroup, bodyguardRelationshipGroup)
        
        local enemyGroups = {
            "CIVMALE", "CIVFEMALE", "COP", "SECURITY_GUARD", "PRIVATE_SECURITY",
            "AMBIENT_GANG_LOST", "AMBIENT_GANG_MEXICAN", "AMBIENT_GANG_FAMILY",
            "AMBIENT_GANG_BALLAS", "AMBIENT_GANG_MARABUNTE", "HATES_PLAYER",
            "ARMY"
        }
        for _, groupName in ipairs(enemyGroups) do
            SetRelationshipBetweenGroups(5, bodyguardRelationshipGroup, GetHashKey(groupName))
        end

        for i = 1, 10 do
            local modelName = bikiniModels[i]
            local modelHash = GetHashKey(modelName)
            
            RequestModel(modelHash)
            while not HasModelLoaded(modelHash) do Citizen.Wait(0) end
            
            local spawnPos = pCoords + vector3(math.random(-5, 5), math.random(-5, 5), 0)
            local guard = CreatePed(5, modelHash, spawnPos.x, spawnPos.y, spawnPos.z, 0.0, true, true)
            
            SetEntityInvincible(guard, true)
            SetPedRelationshipGroupHash(guard, bodyguardRelationshipGroup)
            
            -- HARD LOYALTY & STATS
            SetCanAttackFriendly(guard, false, false)
            SetPedConfigFlag(guard, 281, true) -- Can't kill teammates
            SetPedConfigFlag(guard, 2, true)   -- No fear
            SetPedCanRagdoll(guard, false)
            SetPedAccuracy(guard, 100)
            
            -- COMBAT STATS
            SetPedCombatAttributes(guard, 46, true) -- Always fight
            SetPedCombatAttributes(guard, 5, true)  -- Fight unarmed
            SetPedCombatAttributes(guard, 16, true) -- Don't stop until dead
            SetPedCombatAttributes(guard, 20, true) 
            SetPedCombatAttributes(guard, 52, true) 
            SetPedCombatRange(guard, 0) -- 0: Near (Melee)
            SetPedCombatAbility(guard, 100) 
            SetPedFleeAttributes(guard, 0, false) 
            
            -- No weapons, just hands
            RemoveAllPedWeapons(guard, true)
            
            table.insert(spawnedBodyguards, guard)
        end
    else
        for _, guard in ipairs(spawnedBodyguards) do
            if DoesEntityExist(guard) then
                DeleteEntity(guard)
            end
        end
        spawnedBodyguards = {}
    end
    SyncUI()
end, false)

-- NUI Callbacks
RegisterNUICallback('togglePower', function(data, cb)
    local id = data.id
    print("DEBUG: Toggling power " .. tostring(id))
    if id == 'fly' then ExecuteCommand('fly')
    elseif id == 'speed' then ExecuteCommand('speed')
    elseif id == 'thunder' then ExecuteCommand('thunder')
    elseif id == 'lasers' then ExecuteCommand('lasers')
    elseif id == 'water' then ExecuteCommand('water')
    elseif id == 'pyro' then ExecuteCommand('pyro')
    elseif id == 'undead' then ExecuteCommand('undead')
    elseif id == 'blackhole' then ExecuteCommand('blackhole')
    elseif id == 'freeze' then ExecuteCommand('freeze')
    elseif id == 'telek' then ExecuteCommand('telek')
    elseif id == 'ghost' then ExecuteCommand('ghost')
    elseif id == 'meteor' then ExecuteCommand('meteor')
    elseif id == 'shield' then ExecuteCommand('shield')
    elseif id == 'magneto' then ExecuteCommand('magneto')
    elseif id == 'titan' then ExecuteCommand('titan')
    elseif id == 'earth' then ExecuteCommand('earth')
    elseif id == 'pulse' then ExecuteCommand('pulse')
    elseif id == 'invincible' then ExecuteCommand('invincible')
    elseif id == 'hulk' then ExecuteCommand('hulk')
    elseif id == 'fireman' then ExecuteCommand('fireman')
    elseif id == 'autokiller' then ExecuteCommand('autokiller')
    elseif id == 'bodyguard' then ExecuteCommand('bodyguard')
    end
    SendNUIMessage({ type = 'show', powers = powers })
    cb('ok')
end)

RegisterNUICallback('close', function(data, cb)
    uiOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ type = 'hide' })
    cb('ok')
end)

function SyncUI()
    SendNUIMessage({ type = 'sync', powers = powers })
end

local waterPtfx = nil
local lastAutoKillTime = 0
local akState = "IDLE"
local akTarget = nil
local lastAkStateChange = 0

-- Main Loop
Citizen.CreateThread(function()
    RequestNamedPtfxAsset("core")
    while not HasNamedPtfxAssetLoaded("core") do
        Citizen.Wait(10)
    end
    
    while true do
        local ped = PlayerPedId()
        
        -- 1. Flight Logic
        if powers.fly then
            SetEntityInvincible(ped, true)
            if IsControlPressed(0, 32) then -- W
                local fw = GetEntityForwardVector(ped)
                ApplyForceToEntity(ped, 1, fw.x * 20.0, fw.y * 20.0, fw.z * 10.0, 0,0,0, 0, false, true, true, false, true)
            end
            if IsControlPressed(0, 22) then -- Space (Up)
                ApplyForceToEntity(ped, 1, 0.0, 0.0, 20.0, 0,0,0, 0, false, true, true, false, true)
            end
            if IsControlPressed(0, 36) then -- L-CTRL (Down)
                ApplyForceToEntity(ped, 1, 0.0, 0.0, -20.0, 0,0,0, 0, false, true, true, false, true)
            end
            local vel = GetEntityVelocity(ped)
            SetEntityVelocity(ped, vel.x, vel.y, vel.z * 0.9)
        end

        -- 23. Fireman Logic
        if powers.fireman then
            SetEntityInvincible(ped, true)
            SetPedCanRagdoll(ped, false)
            SetEntityHealth(ped, 200) -- Force health to max
            ClearPedBloodDamage(ped)  -- Prevent bloody visual from phantom hits
            
            -- Glowing Aura
            DrawLightWithRange(GetEntityCoords(ped), 255, 120, 0, 3.0, 15.0)

            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 then
                -- Player is in a vehicle
                SetEntityInvincible(veh, true) -- Protect vehicle from fire damage
                if #firemanWheels == 0 then
                    local wheelBones = {"wheel_lf", "wheel_rf", "wheel_lr", "wheel_rr"}
                    for _, boneName in ipairs(wheelBones) do
                        local boneIdx = GetEntityBoneIndexByName(veh, boneName)
                        if boneIdx ~= -1 then
                            UseParticleFxAssetNextCall("core")
                            local fx = StartNetworkedParticleFxLoopedOnEntityBone("ent_ray_heli_aprtmnt_l_fire", veh, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, boneIdx, 0.35, false, false, false)
                            if fx ~= 0 then table.insert(firemanWheels, fx) end
                        end
                    end
                end
                -- Hide Ped Flames if they exist
                if #firemanEffects > 0 then
                    for _, fx in ipairs(firemanEffects) do StopParticleFxLooped(fx, 0) end
                    firemanEffects = {}
                end
            else
                -- Player is NOT in a vehicle
                if #firemanWheels > 0 then
                    for _, fx in ipairs(firemanWheels) do StopParticleFxLooped(fx, 0) end
                    firemanWheels = {}
                end
                -- Ped Flames (Full Body Mesh)
                if lastHulkState ~= powers.hulk then
                    for _, fx in ipairs(firemanEffects) do StopParticleFxLooped(fx, 0) end
                    firemanEffects = {}
                    lastHulkState = powers.hulk
                    firemanRefreshTimer = 500 -- Wait 500ms for scaling to complete
                end

                if firemanRefreshTimer > 0 then
                    firemanRefreshTimer = firemanRefreshTimer - 10 -- Reduce timer (loops every ~10ms via Citizen.Wait(0) inside superpowers script logic)
                end

                if #firemanEffects > 0 then
                    if not DoesParticleFxLoopedExist(firemanEffects[1]) then
                        firemanEffects = {} -- Force refresh if particles were lost
                    end
                end

                if #firemanEffects == 0 and firemanRefreshTimer <= 0 then
                    local fireBones = {
                        {id = 31086, scale = 0.015}, -- Head (Tiny)
                        {id = 24817, scale = 0.04},  -- Spine1
                        {id = 24818, scale = 0.04},  -- Spine2
                        {id = 11816, scale = 0.12},  -- Pelvis
                        {id = 57005, scale = 0.12},  -- L Hand
                        {id = 18905, scale = 0.12},  -- R Hand
                        {id = 58271, scale = 0.13},  -- L Thigh
                        {id = 51826, scale = 0.13},  -- R Thigh
                        {id = 14201, scale = 0.1},   -- L Foot
                        {id = 52301, scale = 0.1}    -- R Foot
                    }
                    
                    local hScale = powers.hulk and 1.6 or 1.0 -- Increased to 1.6 for Hulk visibility
                    for _, bone in ipairs(fireBones) do
                        local finalScale = bone.scale * hScale
                        -- Force minimum visible size for Hulk mesh
                        if powers.hulk and finalScale < 0.1 then finalScale = 0.1 end
                        
                        UseParticleFxAssetNextCall("core")
                        local fx = StartNetworkedParticleFxLoopedOnEntityBone("ent_ray_heli_aprtmnt_l_fire", ped, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, bone.id, finalScale, false, false, false)
                        if fx ~= 0 then table.insert(firemanEffects, fx) end
                    end
                end
            end
        else
            -- Ensure wheels and vehicle invincibility are cleaned up
            if #firemanWheels > 0 then
                for _, fx in ipairs(firemanWheels) do StopParticleFxLooped(fx, 0) end
                firemanWheels = {}
                
                local veh = GetVehiclePedIsIn(ped, true) -- true for last vehicle
                if veh ~= 0 then
                    SetEntityInvincible(veh, false)
                end
            end
        end
        -- 2. Thunder Logic (Aimed Strike with X)
        if powers.thunder and IsControlJustPressed(0, 73) then
            local camRot = GetGameplayCamRot(2)
            local camCoords = GetGameplayCamCoord()
            local fw = RotationToDirection(camRot)
            local target = camCoords + (fw * 150.0)
            local ray = StartShapeTestRay(camCoords.x, camCoords.y, camCoords.z, target.x, target.y, target.z, -1, ped, 0)
            local _, hit, endCoords, _, _ = GetShapeTestResult(ray)
            if hit then
                AddExplosion(endCoords.x, endCoords.y, endCoords.z, 29, 1.0, true, false, 1.0)
                Citizen.Wait(100)
                AddExplosion(endCoords.x, endCoords.y, endCoords.z + 2.0, 29, 0.5, true, false, 1.0)
            end
        end

        -- 3. Laser Logic (While holding X)
        if powers.lasers and IsControlPressed(0, 73) then
            if not laserSoundId then
                laserSoundId = GetSoundId()
                RequestAmbientAudioBank("WELDING_SOUNDSET", false)
                PlaySoundFromEntity(laserSoundId, "WELDING_LOOP", ped, "WELDING_SOUNDSET", 0, 0)
            end
            local camRot = GetGameplayCamRot(2)
            local fw = RotationToDirection(camRot)
            local camCoords = GetGameplayCamCoord()
            
            -- Visual point of origin (Bones might be nil if ped is resetting)
            local leftEye = GetPedBoneCoords(ped, 31086, 0.05, 0.022, 0.0)
            local rightEye = GetPedBoneCoords(ped, 31086, 0.05, -0.022, 0.0)
            
            if leftEye and rightEye then
                local target = camCoords + (fw * 100.0)
                
                -- Ignore player and their vehicle
                local ignoreEnt = ped
                if IsPedInAnyVehicle(ped, false) then ignoreEnt = GetVehiclePedIsIn(ped, false) end
                
                -- RAYCAST FROM CAMERA (Much more accurate and avoids self-hit on Hulk model)
                local ray = StartShapeTestRay(camCoords.x, camCoords.y, camCoords.z, target.x, target.y, target.z, -1, ignoreEnt, 0)
                local _, hit, endCoords, _, entity = GetShapeTestResult(ray)
                
                -- Fallback if no hit
                if not hit or endCoords == vector3(0,0,0) then endCoords = target end

                -- Eye Glow Marker
                DrawMarker(28, leftEye.x, leftEye.y, leftEye.z, 0,0,0, 0,0,0, 0.05, 0.05, 0.05, 255, 0, 0, 200, false, false, 2, false, nil, nil, false)
                DrawMarker(28, rightEye.x, rightEye.y, rightEye.z, 0,0,0, 0,0,0, 0.05, 0.05, 0.05, 255, 0, 0, 200, false, false, 2, false, nil, nil, false)

                -- Thickened Beam Visuals
                for i = -1, 1 do
                    local offset = i * 0.01
                    DrawLine(leftEye.x, leftEye.y, leftEye.z + offset, endCoords.x, endCoords.y, endCoords.z + offset, 255, 0, 0, 255)
                    DrawLine(rightEye.x, rightEye.y, rightEye.z + offset, endCoords.x, endCoords.y, endCoords.z + offset, 255, 0, 0, 255)
                end
                DrawLine(leftEye.x, leftEye.y, leftEye.z, endCoords.x, endCoords.y, endCoords.z, 255, 200, 0, 255)
                DrawLine(rightEye.x, rightEye.y, rightEye.z, endCoords.x, endCoords.y, endCoords.z, 255, 200, 0, 255)

                if hit then
                    -- Impact Effects
                    DrawMarker(28, endCoords.x, endCoords.y, endCoords.z, 0,0,0, 0,0,0, 0.1, 0.1, 0.1, 255, 100, 0, 255, false, false, 2, false, nil, nil, false)
                    
                    if GetGameTimer() % 10 == 0 then
                        UseParticleFxAssetNextCall("core")
                        StartNetworkedParticleFxNonLoopedAtCoord("ent_dst_electrical", endCoords.x, endCoords.y, endCoords.z, 0.0, 0.0, 0.0, 0.5, false, false, false)
                    end

                    if GetGameTimer() % 100 == 0 then
                        AddExplosion(endCoords.x, endCoords.y, endCoords.z, 30, 0.05, false, false, 0.05)
                        if not DoesEntityExist(entity) then
                            StartScriptFire(endCoords.x, endCoords.y, endCoords.z - 0.5, 25, false)
                        end
                    end
                    
                    if DoesEntityExist(entity) then
                        NetworkRequestControlOfEntity(entity)
                        if IsEntityAPed(entity) and not IsPedAPlayer(entity) then 
                            ApplyDamageToPed(entity, 5, false) 
                            StartEntityFire(entity)
                        elseif IsEntityAVehicle(entity) then
                            SetVehicleBodyHealth(entity, GetVehicleBodyHealth(entity) - 15.0)
                            StartEntityFire(entity)
                        end
                    end
                end
            end
        else
            if laserSoundId then
                StopSound(laserSoundId)
                ReleaseSoundId(laserSoundId)
                laserSoundId = nil
            end
        end

        -- 4. Water Logic (Hydro King - Targeted Blast)
        if powers.water then
            SetSwimMultiplierForPlayer(PlayerId(), 1.49)
            if IsPedSwimming(ped) then SetPedMaxTimeUnderwater(ped, 1000.0) end
            
            if IsControlPressed(0, 38) then -- E key
                local handCoords = GetPedBoneCoords(ped, 57005, 0.1, 0.0, 0.0)
                local camRot = GetGameplayCamRot(2)
                local camCoords = GetGameplayCamCoord()
                local fw = RotationToDirection(camRot)
                local target = camCoords + (fw * 50.0)
                
                -- Raycast for precision hit
                local ray = StartShapeTestRay(handCoords.x, handCoords.y, handCoords.z, target.x, target.y, target.z, -1, ped, 0)
                local _, hit, endCoords, _, entity = GetShapeTestResult(ray)
                
                if not waterPtfx then
                    UseParticleFxAssetNextCall("core")
                    waterPtfx = StartParticleFxLoopedOnPedBone("water_cannon", ped, 0.0, 0.0, 0.0, 0.0, 90.0, 0.0, 57005, 0.1, false, false, false)
                    SetParticleFxLoopedAlpha(waterPtfx, 0.9)
                    SetParticleFxLoopedScale(waterPtfx, 2.0)
                end
                
                -- Draw Visual Slanting Stream
                DrawLine(handCoords.x, handCoords.y, handCoords.z, endCoords.x, endCoords.y, endCoords.z, 0, 200, 255, 255)
                
                -- Impact and Attack logic
                if hit then
                    if GetGameTimer() % 10 == 0 then
                        AddExplosion(endCoords.x, endCoords.y, endCoords.z, 13, 2.0, true, false, 1.0) -- Stronger water impact
                    end
                    if DoesEntityExist(entity) then
                        ApplyForceToEntity(entity, 1, fw.x * 50.0, fw.y * 50.0, fw.z * 20.0, 0,0,0, 0, false, true, true, false, true)
                    end
                end
            else
                if waterPtfx then
                    StopParticleFxLooped(waterPtfx, 0)
                    waterPtfx = nil
                end
            end
        else
            if waterPtfx then
                StopParticleFxLooped(waterPtfx, 0)
                waterPtfx = nil
            end
        end

        -- 5. Human Torch Logic
        if powers.pyro then
            SetEntityInvincible(ped, true)
            if GetEntitySpeed(ped) > 1.0 then
                local c = GetEntityCoords(ped)
                StartScriptFire(c.x, c.y, c.z - 1.0, 25, false)
            end
            if IsControlJustPressed(0, 73) then -- X key
                local handCoords = GetPedBoneCoords(ped, 57005, 0.1, 0.0, 0.0)
                local camRot = GetGameplayCamRot(2)
                local fw = RotationToDirection(camRot)
                local target = GetGameplayCamCoord() + (fw * 50.0)
                local ray = StartShapeTestRay(handCoords.x, handCoords.y, handCoords.z, target.x, target.y, target.z, -1, ped, 0)
                local _, hit, endCoords, _, _ = GetShapeTestResult(ray)
                AddExplosion(endCoords.x, endCoords.y, endCoords.z, 12, 5.0, true, false, 1.0)
            end
        end

        -- 6. Necromancy Logic
        if powers.undead then
            local peds = GetGamePool("CPed")
            for _, victim in ipairs(peds) do
                if victim ~= ped and IsPedDeadOrDying(victim) then
                    local dist = #(GetEntityCoords(ped) - GetEntityCoords(victim))
                    if dist < 20.0 then
                        ResurrectPed(victim)
                        ReviveInjuredPed(victim)
                        SetEntityHealth(victim, 200)
                        ClearPedTasksImmediately(victim)
                        SetPedRelationshipGroupHash(victim, GetHashKey("PLAYER"))
                        TaskFollowToOffsetOfEntity(victim, ped, 0.0, -2.0, 0.0, 5.0, -1, 1.0, true)
                    end
                end
            end
        end

        -- 7. Gravity Well (Black Hole)
        if powers.blackhole then
            local camRot = GetGameplayCamRot(2)
            local fw = RotationToDirection(camRot)
            local wellPos = GetEntityCoords(ped) + (fw * 15.0)
            DrawMarker(28, wellPos.x, wellPos.y, wellPos.z, 0,0,0, 0,0,0, 5.0, 5.0, 5.0, 0, 0, 0, 200, false, false, 2, false, nil, nil, false)
            local vehicles = GetGamePool("CVehicle")
            for _, veh in ipairs(vehicles) do
                local vc = GetEntityCoords(veh)
                local dv = wellPos - vc
                local dist = #dv
                if dist < 50.0 then
                    local force = (dv / (dist + 0.1)) * (50.0 - dist) * 2.0
                    ApplyForceToEntity(veh, 1, force.x, force.y, force.z, 0,0,0, 0, false, true, true, false, true)
                end
            end
            if GetGameTimer() % 5000 < 100 then
                AddExplosion(wellPos.x, wellPos.y, wellPos.z, 59, 10.0, true, false, 5.0)
            end
        end

        -- 8. Time Stop Logic
        if powers.freeze then
            local peds = GetGamePool("CPed")
            for _, p in ipairs(peds) do
                if p ~= ped then FreezeEntityPosition(p, true) end
            end
            local vehs = GetGamePool("CVehicle")
            for _, v in ipairs(vehs) do
                FreezeEntityPosition(v, true)
            end
        end

        -- 9. Telekinesis Logic
        if powers.telek then
            local camRot = GetGameplayCamRot(2)
            local fw = RotationToDirection(camRot)
            -- Extended distance (50.0 meters)
            local rayPoint = GetGameplayCamCoord() + (fw * 50.0) 
            local grabPoint = GetGameplayCamCoord() + (fw * 15.0) -- Hold point is closer to look cool
            
            if IsControlPressed(0, 38) then -- E to Grab
                if not tkEntity then
                    -- Flag 22 = Vehicles (2) + Peds (4) + Objects (16)
                    local ray = StartShapeTestRay(GetGameplayCamCoord().x, GetGameplayCamCoord().y, GetGameplayCamCoord().z, rayPoint.x, rayPoint.y, rayPoint.z, 22, ped, 0)
                    local _, hit, _, _, entity = GetShapeTestResult(ray)
                    if hit and DoesEntityExist(entity) then
                        tkEntity = entity
                        NetworkRequestControlOfEntity(tkEntity)
                    end
                end
                
                if tkEntity then
                    local ec = GetEntityCoords(tkEntity)
                    local diff = grabPoint - ec
                    
                    -- Restore the "Rubber" feel with force instead of direct velocity
                    ApplyForceToEntity(tkEntity, 1, diff.x * 15.0, diff.y * 15.0, diff.z * 15.0, 0,0,0, 0, false, true, true, false, true)
                    
                    -- Prevent the object from killing the player (No Collision)
                    SetEntityNoCollisionEntity(tkEntity, ped, true)
                    SetEntityInvincible(ped, true) -- Safety buffer
                    
                    DrawLine(grabPoint.x, grabPoint.y, grabPoint.z, ec.x, ec.y, ec.z, 255, 255, 0, 255)
                    
                    -- Optional: Keep the rotation lock as it makes it easier to aim even with rubber effect
                    SetEntityRotation(tkEntity, camRot.x, camRot.y, camRot.z, 2, true)
                end
            elseif tkEntity then
                -- Launch on release
                ApplyForceToEntity(tkEntity, 1, fw.x * 500.0, fw.y * 500.0, fw.z * 100.0, 0,0,0, 0, false, true, true, false, true)
                
                -- Reset invincibility safely
                if not powers.shield and not powers.pyro and not powers.fly then
                    SetEntityInvincible(ped, false)
                end
                
                tkEntity = nil
            end
        end

        -- 10. Meteor Strike Logic
        if powers.meteor and IsControlJustPressed(0, 73) then -- X to strike
            local camRot = GetGameplayCamRot(2)
            local camCoords = GetGameplayCamCoord()
            local fw = RotationToDirection(camRot)
            local target = camCoords + (fw * 150.0)
            local ray = StartShapeTestRay(camCoords.x, camCoords.y, camCoords.z, target.x, target.y, target.z, -1, ped, 0)
            local _, hit, endCoords, _, _ = GetShapeTestResult(ray)
            if hit then
                Citizen.CreateThread(function()
                    local meteorPos = endCoords + vector3(0, 0, 100.0)
                    TriggerEvent('chat:addMessage', { args = { '^3Superpowers^7', '^1METEOR INCOMING!' } })
                    while #(meteorPos - endCoords) > 2.0 do
                        meteorPos = meteorPos + (vector3(0, 0, -5.0))
                        DrawMarker(28, meteorPos.x, meteorPos.y, meteorPos.z, 0,0,0, 0,0,0, 5.0, 5.0, 5.0, 255, 100, 0, 200, false, false, 2, false, nil, nil, false)
                        UseParticleFxAssetNextCall("core")
                        StartNetworkedParticleFxNonLoopedAtCoord("exp_grd_fire", meteorPos.x, meteorPos.y, meteorPos.z, 0,0,0, 2.0, false, false, false)
                        Citizen.Wait(10)
                    end
                    AddExplosion(endCoords.x, endCoords.y, endCoords.z, 5, 10.0, true, false, 5.0)
                    AddExplosion(endCoords.x, endCoords.y, endCoords.z, 29, 5.0, true, false, 2.0)
                end)
            end
        end

        -- 11. Force Field Logic
        if powers.shield then
            SetEntityInvincible(ped, true)
            local pc = GetEntityCoords(ped)
            local entities = GetGamePool("CVehicle")
            for _, ent in ipairs(entities) do
                local ec = GetEntityCoords(ent)
                local dist = #(pc - ec)
                if dist < 5.0 then
                    local dir = ec - pc
                    local force = (dir / dist) * 50.0
                    ApplyForceToEntity(ent, 1, force.x, force.y, force.z, 0,0,0, 0, false, true, true, false, true)
                end
            end
            local peds = GetGamePool("CPed")
            for _, ent in ipairs(peds) do
                if ent ~= ped then
                    local ec = GetEntityCoords(ent)
                    local dist = #(pc - ec)
                    if dist < 5.0 then
                        local dir = ec - pc
                        local force = (dir / dist) * 50.0
                        ApplyForceToEntity(ent, 1, force.x, force.y, force.z, 0,0,0, 0, false, true, true, false, true)
                    end
                end
            end
        else
             -- Only reset if pyro isn't active
            if not powers.pyro and not powers.fly then
                SetEntityInvincible(ped, false)
            end
        end

        -- 12. Magneto Mode Logic
        if powers.magneto then
            local pc = GetEntityCoords(ped)
            local vehicles = GetGamePool("CVehicle")
            for _, veh in ipairs(vehicles) do
                local vc = GetEntityCoords(veh)
                local dist = #(pc - vc)
                if dist < 30.0 then
                    if GetGameTimer() % 100 == 0 then
                        SetVehicleDoorBroken(veh, math.random(0, 5), true)
                    end
                    local force = vector3(0, 0, 10.0) + (pc - vc) * -0.5
                    ApplyForceToEntity(veh, 1, force.x, force.y, force.z, 0,0,0, 0, false, true, true, false, true)
                end
            end
        end

        -- 13. Earth Bending Logic
        if powers.earth then
            if IsControlJustPressed(0, 38) then -- E to Rip Rock
                local pc = GetEntityCoords(ped)
                local fw = GetEntityForwardVector(ped)
                local rockPos = pc + (fw * 3.0)
                
                -- Spawn Rock
                local model = GetHashKey("prop_rock_1_a")
                RequestModel(model)
                while not HasModelLoaded(model) do Citizen.Wait(0) end
                
                local rock = CreateObject(model, rockPos.x, rockPos.y, rockPos.z, true, true, true)
                SetEntityAlpha(rock, 100, false)
                
                -- Particle Effect
                UseParticleFxAssetNextCall("core")
                StartNetworkedParticleFxNonLoopedAtCoord("exp_grd_rpg_post", rockPos.x, rockPos.y, rockPos.z, 0,0,0, 2.0, false, false, false)
                
                Citizen.CreateThread(function()
                    local held = true
                    while held do
                        local camRot = GetGameplayCamRot(2)
                        local cfw = RotationToDirection(camRot)
                        local holdPos = GetGameplayCamCoord() + (cfw * 5.0)
                        SetEntityCoords(rock, holdPos.x, holdPos.y, holdPos.z, false, false, false, true)
                        DrawLine(pc.x, pc.y, pc.z, holdPos.x, holdPos.y, holdPos.z, 139, 69, 19, 255)
                        
                        if IsControlJustReleased(0, 38) then
                            SetEntityAlpha(rock, 255, false)
                            SetEntityRecordsCollisions(rock, true)
                            ApplyForceToEntity(rock, 1, cfw.x * 300.0, cfw.y * 300.0, cfw.z * 50.0, 0,0,0, 0, false, true, true, false, true)
                            held = false
                            
                            -- Impact Damage Logic
                            Citizen.CreateThread(function()
                                local impact = false
                                local start = GetGameTimer()
                                while not impact and GetGameTimer() - start < 5000 do
                                    Citizen.Wait(0)
                                    if DoesEntityExist(rock) then
                                        local rc = GetEntityCoords(rock)
                                        if HasEntityCollidedWithAnything(rock) or GetEntitySpeed(rock) < 2.0 then
                                            AddExplosion(rc.x, rc.y, rc.z, 5, 2.0, true, false, 1.0) -- Sticky bomb style explosion
                                            impact = true
                                        end
                                    else break end
                                end
                                if DoesEntityExist(rock) then DeleteObject(rock) end
                            end)
                        end
                        Citizen.Wait(0)
                    end
                end)
            end
        end

        -- 14. Gravity Pulse Logic
        if powers.pulse and IsControlJustPressed(0, 73) then -- X to Pulse
            local pc = GetEntityCoords(ped)
            -- Visual Ring
            DrawMarker(1, pc.x, pc.y, pc.z - 1.0, 0,0,0, 0,0,0, 40.0, 40.0, 2.0, 128, 0, 128, 150, false, false, 2, false, nil, nil, false)
            
            local vehs = GetGamePool("CVehicle")
            for _, v in ipairs(vehs) do
                local vc = GetEntityCoords(v)
                local dist = #(pc - vc)
                if dist < 20.0 then
                    local dir = vc - pc
                    local force = (dir / dist) * 100.0
                    ApplyForceToEntity(v, 1, force.x, force.y, force.z + 10.0, 0,0,0, 0, false, true, true, false, true)
                end
            end
            
            local peds = GetGamePool("CPed")
            for _, p in ipairs(peds) do
                if p ~= ped then
                    local vc = GetEntityCoords(p)
                    local dist = #(pc - vc)
                    if dist < 20.0 then
                        local dir = vc - pc
                        local force = (dir / dist) * 100.0
                        ApplyForceToEntity(p, 1, force.x, force.y, force.z + 10.0, 0,0,0, 0, false, true, true, false, true)
                    end
                end
            end
            AddExplosion(pc.x, pc.y, pc.z, 29, 0.0, false, false, 0.0) -- Force sound/camera shake
        end

        -- 20. Invincibility Logic
        if powers.invincible then
            SetEntityInvincible(ped, true)
            SetPedCanRagdoll(ped, false)
            ClearPedBloodDamage(ped)
            ResetPedVisibleDamage(ped)
            ClearPedLastWeaponDamage(ped)
        else
            if not powers.pyro and not powers.fly and not powers.shield and not powers.fireman then
                SetEntityInvincible(ped, false)
                SetPedCanRagdoll(ped, true)
            end
        end

        -- 21. Hulk Logic
        if powers.hulk then
            SetPedCanRagdoll(ped, false)
            SetPlayerMeleeWeaponDamageModifier(PlayerId(), 20.0) -- Increased strength
            SetRunSprintMultiplierForPlayer(PlayerId(), 1.4) -- Hulk speed
            SetEntityInvincible(ped, true)

            -- Fixed Height Super Jump (with Forward Momentum)
            if IsPedJumping(ped) then
                if not isHulkJumping then
                    local fw = GetEntityForwardVector(ped)
                    local jumpForce = 20.0
                    local forwardMult = 35.0
                    
                    if GetEntitySpeed(ped) > 1.0 then
                        ApplyForceToEntity(ped, 1, fw.x * forwardMult, fw.y * forwardMult, jumpForce, 0,0,0, 0, false, true, true, false, true)
                    else
                        ApplyForceToEntity(ped, 1, 0.0, 0.0, jumpForce, 0,0,0, 0, false, true, true, false, true)
                    end
                    
                    isHulkJumping = true
                    jumpTimer = GetGameTimer() + 500 -- Cooldown for landing check
                end
            end

            -- Land Damage (Shockwave on landing)
            if isHulkJumping and GetGameTimer() > (jumpTimer or 0) and not IsEntityInAir(ped) then
                local coords = GetEntityCoords(ped)
                
                -- The Explosion
                AddExplosion(coords.x, coords.y, coords.z - 1.0, 29, 3.0, true, false, 1.0)
                
                -- Stabilize Hulk
                isHulkJumping = false
                SetPedCanRagdoll(ped, false)
                SetEntityVelocity(ped, 0.0, 0.0, 0.0)
                ClearPedTasksImmediately(ped)
                
                -- Temporary anti-ragdoll burst
                Citizen.CreateThread(function()
                    local stopTime = GetGameTimer() + 500
                    while GetGameTimer() < stopTime do
                        SetPedCanRagdoll(ped, false)
                        if not IsEntityInAir(ped) then
                            SetEntityVelocity(ped, 0.0, 0.0, 0.0)
                        end
                        Citizen.Wait(0)
                    end
                end)
            end

            -- Hulk Fighting Power (Explosive Punches)
            if IsPedPerformingMeleeAction(ped) then
                local target = GetMeleeTargetForPed(ped)
                if DoesEntityExist(target) then
                    local tc = GetEntityCoords(target)
                    if GetGameTimer() % 100 == 0 then -- Prevent too many explosions
                        AddExplosion(tc.x, tc.y, tc.z, 29, 0.5, true, false, 0.5)
                        if IsEntityAVehicle(target) then
                            ApplyForceToEntity(target, 1, 0, 0, 20.0, 0,0,0, 0, false, true, true, false, true)
                        end
                    end
                end
            end

            -- Hulk Smash (CAPSLOCK Key)
            if IsControlJustPressed(0, 137) and not IsPedInAnyVehicle(ped, false) then
                Citizen.CreateThread(function()
                    local smashPed = PlayerPedId()
                    local coords = GetEntityCoords(smashPed)
                    RequestAnimDict("anim@heists@ornate_bank@bomb_heist@")
                    while not HasAnimDictLoaded("anim@heists@ornate_bank@bomb_heist@") do Citizen.Wait(0) end
                    TaskPlayAnim(smashPed, "anim@heists@ornate_bank@bomb_heist@", "thermal_charge", 8.0, -8.0, 1000, 1, 0, false, false, false)
                    
                    Citizen.Wait(500)
                    AddExplosion(coords.x, coords.y, coords.z - 1.0, 29, 5.0, true, false, 2.0)
                    
                    -- Knock away nearby entities
                    local shockwave = 20.0
                    local peds = GetGamePool("CPed")
                    for _, p in ipairs(peds) do
                        if p ~= smashPed then
                            local pc = GetEntityCoords(p)
                            local dist = #(coords - pc)
                            if dist < shockwave then
                                local dir = pc - coords
                                ApplyForceToEntity(p, 1, dir.x * 60.0, dir.y * 60.0, 30.0, 0,0,0, 0, false, true, true, false, true)
                            end
                        end
                    end
                    local vehicles = GetGamePool("CVehicle")
                    for _, v in ipairs(vehicles) do
                        local vc = GetEntityCoords(v)
                        local dist = #(coords - vc)
                        if dist < shockwave then
                            local dir = vc - coords
                            ApplyForceToEntity(v, 1, dir.x * 60.0, dir.y * 60.0, 30.0, 0,0,0, 0, false, true, true, false, true)
                        end
                    end
                end)
            end
        else
            if not powers.speed then
                SetRunSprintMultiplierForPlayer(PlayerId(), 1.0)
            end
        end
        
        -- 24. Auto-Killer AI Logic
        if powers.autokiller then
            -- 1. Find target if we don't have one or it died
            if not akTarget or not DoesEntityExist(akTarget) or IsPedDeadOrDying(akTarget, true) then
                akTarget = nil
                
                -- Only scan for new targets every 2 seconds
                if GetGameTimer() - lastAutoKillTime > 2000 then
                    lastAutoKillTime = GetGameTimer()
                    local peds = GetGamePool("CPed")
                    local closestDist = 100.0 -- 100m vision range
                    local myCoords = GetEntityCoords(ped)

                    for _, p in ipairs(peds) do
                        if p ~= ped and not IsPedAPlayer(p) and not IsPedDeadOrDying(p, true) then
                            local dist = #(myCoords - GetEntityCoords(p))
                            if dist < closestDist then
                                -- Line of sight check
                                if HasEntityClearLosToEntity(ped, p, 17) then
                                    closestDist = dist
                                    akTarget = p
                                end
                            end
                        end
                    end
                    
                    if akTarget then
                        akState = "CHASING"
                        TriggerEvent('chat:addMessage', { args = { '^8[Auto-Killer]^7', 'Target Acquired. Engaging.' } })
                        -- Chase the target at run speed (2.0)
                        TaskGoToEntity(ped, akTarget, -1, 1.0, 2.0, 0, 0)
                    else
                        if akState ~= "WANDERING" or GetGameTimer() - lastAkStateChange > 5000 then
                            akState = "WANDERING"
                            lastAkStateChange = GetGameTimer()
                            TaskWanderStandard(ped, 10.0, 10)
                        end
                    end
                end
            else
                -- 2. We have a target, check distance to attack
                local dist = #(GetEntityCoords(ped) - GetEntityCoords(akTarget))
                
                -- Attack Thresholds
                local attackRange = 2.5 -- Melee/Hulk/Fire
                if powers.lasers or powers.meteor or powers.thunder then attackRange = 15.0 end
                
                if dist <= attackRange then
                    if akState ~= "ATTACKING" then
                        akState = "ATTACKING"
                        ClearPedTasks(ped)
                    end
                    
                    local pedCoords = GetEntityCoords(akTarget)
                    TaskTurnPedToFaceEntity(ped, akTarget, 1000)
                    
                    -- Attack Cooldown
                    if GetGameTimer() - lastAutoKillTime > 1500 then
                        lastAutoKillTime = GetGameTimer()
                        
                        -- DYNAMIC POWERS
                        if powers.hulk then
                            -- Hulk Smash Punch
                            AddExplosion(pedCoords.x, pedCoords.y, pedCoords.z, 29, 2.0, true, false, 1.0)
                            ApplyDamageToPed(akTarget, 500, false)
                        elseif powers.fireman then
                            -- Ignite
                            StartEntityFire(akTarget)
                            ApplyDamageToPed(akTarget, 100, false)
                        elseif powers.lasers then
                            -- Laser Eye explosion spark
                            UseParticleFxAssetNextCall("core")
                            StartNetworkedParticleFxNonLoopedAtCoord("ent_dst_electrical", pedCoords.x, pedCoords.y, pedCoords.z, 0.0, 0.0, 0.0, 1.5, false, false, false)
                            AddExplosion(pedCoords.x, pedCoords.y, pedCoords.z, 30, 0.5, true, false, 0.5)
                            ApplyDamageToPed(akTarget, 200, false)
                        else
                            -- Default Lightning Strike
                            AddExplosion(pedCoords.x, pedCoords.y, pedCoords.z, 29, 2.0, true, false, 1.0)
                            ApplyDamageToPed(akTarget, 200, false)
                        end
                        
                        if IsPedDeadOrDying(akTarget, true) then
                            TriggerEvent('chat:addMessage', { args = { '^8[Auto-Killer]^7', 'Target Eliminated.' } })
                            akTarget = nil
                            akState = "WANDERING"
                        end
                    end
                else
                    -- Still too far, keep chasing
                    if akState ~= "CHASING" or GetGameTimer() - lastAkStateChange > 2000 then
                        akState = "CHASING"
                        lastAkStateChange = GetGameTimer()
                        -- Refresh chase task so they don't get stuck
                        TaskGoToEntity(ped, akTarget, -1, 1.0, 2.0, 0, 0)
                    end
                end
            end
        else
            -- Cleanup if autokiller is toggled off
            if akState ~= "IDLE" then
                akState = "IDLE"
                akTarget = nil
                ClearPedTasks(ped)
            end
        end

        -- 25. Bodyguard Logic (NPC Scaring)
        if powers.bodyguard then
            local pc = GetEntityCoords(ped)
            
            -- Keep all 10 guards following
            if GetGameTimer() - lastGuardTaskUpdate > 200 then
                lastGuardTaskUpdate = GetGameTimer()
                
                local playerSpeed = GetEntitySpeed(ped)
                local inVeh = IsPedInAnyVehicle(ped, false)
                local veh = inVeh and GetVehiclePedIsIn(ped, false) or 0

                for i, g in ipairs(spawnedBodyguards) do
                    if DoesEntityExist(g) then
                        local gc = GetEntityCoords(g)
                        local dist = #(pc - gc)
                        
                        -- CIRCLE/PACK OFFSET
                        local personalOffsetX = ((i % 3) - 1) * 2.5
                        local personalOffsetY = (math.floor(i / 3) - 1) * 2.5
                        local targetPos = GetOffsetFromEntityInWorldCoords(ped, personalOffsetX, personalOffsetY, 0.0)

                        if inVeh then
                            -- PLAYER IS IN A VEHICLE
                            local gInVeh = IsPedInAnyVehicle(g, false)
                            if not gInVeh then
                                -- Try to enter available seats
                                local door = i - 2 -- Assign to different doors
                                if AreAnyVehicleSeatsFree(veh) then
                                    if not GetIsTaskActive(g, 160) then -- TaskEnterVehicle
                                        TaskEnterVehicle(g, veh, 5000, -2, 2.0, 1, 0)
                                    end
                                else
                                    -- No seats: Use Physics to chase the car at high speed
                                    local toTarget = pc - gc
                                    local targetDist = #toTarget
                                    if targetDist > 5.0 then
                                        local push = (toTarget / targetDist) * 50.0
                                        ApplyForceToEntity(g, 1, push.x, push.y, push.z, 0,0,0, 0, false, true, true, false, true)
                                    end
                                end
                            end
                        else
                            -- PLAYER IS ON FOOT
                            if IsPedInAnyVehicle(g, false) then
                                TaskLeaveVehicle(g, GetVehiclePedIsIn(g, false), 0)
                            end

                            local toTarget = targetPos - gc
                            local targetDist = #toTarget
                            
                            -- SUPER SPEED CATCH UP
                            if targetDist > 4.0 then
                                local forceMultiplier = 12.0
                                if playerSpeed > 10.0 then forceMultiplier = 50.0 end
                                local push = (toTarget / targetDist) * forceMultiplier
                                ApplyForceToEntity(g, 1, push.x, push.y, push.z, 0,0,0, 0, false, true, true, false, true)
                            end

                            -- COMBAT & FOLLOW
                            if not IsPedInMeleeCombat(g) then
                                if targetDist > 5.0 then
                                    if not GetIsTaskActive(g, 117) then
                                        ClearPedTasks(g)
                                        TaskFollowToOffsetOfEntity(g, ped, personalOffsetX, personalOffsetY, 0.0, 3.0, -1, 1.5, true)
                                    end
                                else
                                    TaskCombatHatedTargetsAroundPed(g, 15.0, 0)
                                end
                            end
                        end

                        -- SPEED & JUMP
                        SetPedMoveRateOverride(g, playerSpeed > 6.0 and 3.0 or 1.2)
                        if (IsPedJumping(g) or IsPedClimbing(g)) then
                            ApplyForceToEntity(g, 1, 0.0, 0.0, 15.0, 0,0,0, 0, false, true, true, false, true)
                        end
                        SetPedConfigFlag(g, 188, true)
                    end
                end

                -- SCARING / PROTECTION
                local pool = GetGamePool("CPed")
                for _, p in ipairs(pool) do
                    if DoesEntityExist(p) and not IsPedAPlayer(p) and not IsPedDeadOrDying(p, true) then
                        local ec = GetEntityCoords(p)
                        if #(pc - ec) < 6.0 then
                            -- Scaring
                            for _, g in ipairs(spawnedBodyguards) do
                                if DoesEntityExist(g) then
                                    TaskSmartFleePed(p, g, 100.0, -1, false, false)
                                    break
                                end
                            end
                        end
                    end
                end
            end
        end

        Citizen.Wait(0)
    end
end)

-- Helper Functions
function RotationToDirection(rotation)
    local z = math.rad(rotation.z)
    local x = math.rad(rotation.x)
    local num = math.abs(math.cos(x))
    return vector3(-math.sin(z) * num, math.cos(z) * num, math.sin(x))
end
