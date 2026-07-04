local spawnedEntities = {}
local crowdGroup = nil
local rallyCam = nil
local campaignActive = false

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

RegisterCommand("campaign", function(source, args, rawCommand)
    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)
    local heading = GetEntityHeading(playerPed)

    -- Cleanup previous spawned ones
    for _, entity in pairs(spawnedEntities) do
        if DoesEntityExist(entity) then
            DeleteEntity(entity)
        end
    end
    spawnedEntities = {}

    -- 1. Spawn a big van to act as the moving platform
    local vehicleModel = joaat("z1f") -- White van like in the picture
    RequestModel(vehicleModel)
    while not HasModelLoaded(vehicleModel) do Wait(10) end
    
    -- Spawn vehicle slightly in front of player so we don't spawn inside them
    local spawnX = coords.x + GetEntityForwardX(playerPed) * 3.0
    local spawnY = coords.y + GetEntityForwardY(playerPed) * 3.0
    
    local vehicle = CreateVehicle(vehicleModel, spawnX, spawnY, coords.z, heading, true, false)
    SetVehicleCustomPrimaryColour(vehicle, 255, 255, 255)
    SetVehicleCustomSecondaryColour(vehicle, 255, 255, 255)
    SetEntityAsMissionEntity(vehicle, true, true)
    
    -- Flag this vehicle as a Campaign Van to disable its powers
    if not DecorIsRegisteredAsType("IsCampaignVan", 2) then
        DecorRegister("IsCampaignVan", 2)
    end
    DecorSetBool(vehicle, "IsCampaignVan", true)
    
    table.insert(spawnedEntities, vehicle)
    
    -- 2. Spawn a Driver to handle the driving
    local driverModel = joaat("s_m_m_chemsec_01")
    RequestModel(driverModel)
    while not HasModelLoaded(driverModel) do Wait(10) end
    local driverPed = CreatePedInsideVehicle(vehicle, 4, driverModel, -1, true, false)
    SetBlockingOfNonTemporaryEvents(driverPed, true)
    table.insert(spawnedEntities, driverPed)

    -- Make the vehicle drive automatically (10 kmh wander)
    TaskVehicleDriveWander(driverPed, vehicle, 10.0 / 3.6, 2883621)

    -- Calculate roof position
    local min, max = GetModelDimensions(vehicleModel)
    local roofHeight = max.z
    
    -- 3. Attach player to the roof so they stay on during movement
    AttachEntityToEntity(playerPed, vehicle, 0, 0.0, 3.0, roofHeight + 1.1, 0.0, 0.0, 0.0, false, false, false, false, 2, true)

    -- 4. Spawn bodyguard on the roof behind the player
    local bodyguardModel = joaat("s_m_y_blackops_01")
    RequestModel(bodyguardModel)
    while not HasModelLoaded(bodyguardModel) do Wait(10) end
    
    local bgPed = CreatePed(4, bodyguardModel, coords.x, coords.y, coords.z, heading, true, false)
    SetEntityAsMissionEntity(bgPed, true, true)
    table.insert(spawnedEntities, bgPed)
    
    -- Attach bodyguard to vehicle roof behind player with correct height offset
    AttachEntityToEntity(bgPed, vehicle, 0, 0.0, 1.5, roofHeight + 1.1, 0.0, 0.0, 0.0, false, false, false, false, 2, true)
    
    -- Give bodyguard a weapon and styling
    GiveWeaponToPed(bgPed, joaat("weapon_combatpistol"), 200, false, true)
    SetCurrentPedWeapon(bgPed, joaat("weapon_combatpistol"), true)
    SetPedAlertness(bgPed, 3)

    -- 3. Spawn massive cheering crowd around the van
    local crowdModels = {
        joaat("a_m_m_hasjew_01"), joaat("a_m_m_skater_01"), joaat("a_m_y_beachvesp_01"),
        joaat("a_m_y_hipster_01"), joaat("a_m_y_latino_01"), joaat("a_m_y_skater_01"),
        joaat("a_f_y_bevhills_01"), joaat("a_f_y_hipster_01"), joaat("a_f_y_tourist_01")
    }
    for _, model in ipairs(crowdModels) do
        RequestModel(model)
        while not HasModelLoaded(model) do Wait(10) end
    end
    
    -- Spawn around 100 pedestrians for a massive rally
    for i = 1, 100 do
        local offsetX, offsetY
        
        -- Distribute crowd to LEFT and RIGHT sides only (strictly side follow)
        local side = math.random(1, 2)
        if side == 1 then -- Left Side
            offsetX = math.random(-15, -6) + 0.0
            offsetY = math.random(-25, 8) + 0.0 -- Long line along the van and behind
        else -- Right Side
            offsetX = math.random(6, 15) + 0.0
            offsetY = math.random(-25, 8) + 0.0 -- Long line along the van and behind
        end

        local spawnCoords = GetOffsetFromEntityInWorldCoords(vehicle, offsetX, offsetY, 0.0)
        
        local model = crowdModels[math.random(#crowdModels)]
        local ped = CreatePed(4, model, spawnCoords.x, spawnCoords.y, spawnCoords.z, 0.0, true, false)
        SetEntityAsMissionEntity(ped, true, true)
        
        -- Relationship and Peacefulness
        if not crowdGroup then
            local _, group = AddRelationshipGroup("CAMPAIGN_CROWD")
            crowdGroup = group
            SetRelationshipBetweenGroups(1, crowdGroup, `PLAYER`)
            SetRelationshipBetweenGroups(1, `PLAYER`, crowdGroup)
        end
        
        SetPedRelationshipGroupHash(ped, crowdGroup)
        SetBlockingOfNonTemporaryEvents(ped, true) 
        SetPedCanRagdollFromPlayerImpact(ped, false)
        SetEntityInvincible(ped, true) -- Prevent them from being hurt by vehicles or escort
        
        -- Flag as Campaign Ped for collision ignoring
        if not DecorIsRegisteredAsType("IsCampaignPed", 2) then
            DecorRegister("IsCampaignPed", 2)
        end
        DecorSetBool(ped, "IsCampaignPed", true)
        
        -- CRITICAL: Disable collision with the vehicle so they don't push it!
        SetEntityNoCollisionEntity(ped, vehicle, true)
        
        table.insert(spawnedEntities, ped)

        -- 3. ADDON: Hand-held Flags (30% chance for an NPC to hold a flag)
        if math.random(1, 100) <= 30 then
            local flagModel = (math.random(1, 2) == 1) and `prop_flag_ls` or `prop_flag_ls_s`
            RequestModel(flagModel)
            while not HasModelLoaded(flagModel) do Wait(0) end
            
            local flagObj = CreateObject(flagModel, spawnCoords.x, spawnCoords.y, spawnCoords.z, true, true, true)
            AttachEntityToEntity(flagObj, ped, GetPedBoneIndex(ped, 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, true, 1, true)
            table.insert(spawnedEntities, flagObj)
        end

        -- Make them sprint to follow the van
        -- Speed 4.0 is a full sprint
        TaskFollowToOffsetOfEntity(ped, vehicle, offsetX, offsetY, 0.0, 4.0, -1, 4.0, true)
    end
    
    -- Play waving animation for player
    local animDict = "anim@mp_player_intcelebrationmale@waving"
    RequestAnimDict(animDict)
    while not HasAnimDictLoaded(animDict) do Wait(10) end
    TaskPlayAnim(playerPed, animDict, "waving", 8.0, -8.0, -1, 49, 0, false, false, false)
    
    -- 4. Automatically trigger the escort convoy (Direct ID trigger for 100% reliability)
    Wait(2000)
    TriggerEvent("autodrive:startEscort", vehicle)
    
    -- 5. ADDON: Aerial Escort (News Helicopter)
    local heliModel = `polmav`
    RequestModel(heliModel)
    while not HasModelLoaded(heliModel) do Wait(10) end
    
    local heliSpawn = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, -30.0, 40.0)
    local heli = CreateVehicle(heliModel, heliSpawn.x, heliSpawn.y, heliSpawn.z + 20.0, heading, true, false)
    SetEntityAsMissionEntity(heli, true, true)
    table.insert(spawnedEntities, heli)
    
    local heliPilot = CreatePedIntoVehicle(heli, 4, `s_m_m_pilot_01`, -1, true, false)
    SetBlockingOfNonTemporaryEvents(heliPilot, true)
    table.insert(spawnedEntities, heliPilot)
    
    -- Task the helicopter to follow the van from 40 meters above
    SetHeliBladesFullSpeed(heli)
    TaskHeliMission(heliPilot, heli, vehicle, playerPed, 0, 0, 0, 23, 20.0, 10.0, -1.0, 40, 40, 5.0, 0)
    
    -- 6. Create a Wide Cinematic Camera in front of the van
    if not DoesCamExist(rallyCam) then
        rallyCam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
        -- Positioned to show the FRONT of the van and the player
        -- We use -14.0 here because the previous 12.0 was showing the back
        AttachCamToEntity(rallyCam, vehicle, 2.0, -14.0, 4.0, true)
        PointCamAtEntity(rallyCam, playerPed, 0.0, 0.0, 1.0, true)
        SetCamFov(rallyCam, 80.0) 
        RenderScriptCams(true, true, 1000, true, false)
    end
    
    -- 7. Random "Vanakam" Emote Loop
    campaignActive = true
    CreateThread(function()
        local namasteDict = "anim@mp_player_intincash_outnamaste"
        local waveDict = "anim@mp_player_intcelebrationmale@waving"
        RequestAnimDict(namasteDict)
        RequestAnimDict(waveDict)
        
        while campaignActive do
            Wait(math.random(8000, 15000)) -- Wait 8-15 seconds
            if not campaignActive then break end
            
            -- Play Vanakam
            TaskPlayAnim(playerPed, namasteDict, "namaste", 8.0, -8.0, 3000, 49, 0, false, false, false)
            Wait(3500)
            
            -- Resume Waving
            if campaignActive then
                TaskPlayAnim(playerPed, waveDict, "waving", 8.0, -8.0, -1, 49, 0, false, false, false)
            end
        end
    end)
    
    print("Campaign Rally spawned!")
end, false)

RegisterCommand("stopcampaign", function()
    ExecuteCommand("clearcampaign")
end, false)

RegisterCommand("clearcampaign", function(source, args, rawCommand)
    for _, entity in pairs(spawnedEntities) do
        if DoesEntityExist(entity) then
            DeleteEntity(entity)
        end
    end
    spawnedEntities = {}
    
    ExecuteCommand("stopescort")
    campaignActive = false
    
    -- Reset Camera
    if DoesCamExist(rallyCam) then
        RenderScriptCams(false, true, 1000, true, false)
        DestroyCam(rallyCam, false)
        rallyCam = nil
    end
    
    local playerPed = PlayerPedId()
    DetachEntity(playerPed, true, false)
    ClearPedTasks(playerPed)
    
    print("Cleared Campaign Rally")
end, false)
