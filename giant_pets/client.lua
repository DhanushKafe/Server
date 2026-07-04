local currentPet = nil
local petAnimals = {
    { name = "Monkey", hash = "a_c_chimp", model = "a_c_chimp" },
    { name = "Boar", hash = "a_c_boar", model = "a_c_boar" },
    { name = "Lion", hash = "a_c_cougar", model = "a_c_cougar" },
    { name = "Deer", hash = "a_c_deer", model = "a_c_deer" },
    { name = "Husky", hash = "a_c_husky", model = "a_c_husky" }
}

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

-- Command to show the list
RegisterCommand("pets", function()
    TriggerEvent("chat:addMessage", {
        color = {255, 100, 0},
        multiline = true,
        args = {"Pet System", "Available Giant Animals: monkey, boar, lion, deer, husky. Use /pet [name] to summon!"}
    })
end, false)

-- Command to summon a pet
RegisterCommand("pet", function(source, args)
    local petName = args[1] and args[1]:lower() or "monkey"
    local modelHash = nil

    -- Find model
    if petName == "monkey" then modelHash = "a_c_chimp"
    elseif petName == "boar" then modelHash = "a_c_boar"
    elseif petName == "lion" then modelHash = "a_c_cougar"
    elseif petName == "deer" then modelHash = "a_c_deer"
    elseif petName == "husky" then modelHash = "a_c_husky"
    else
        TriggerEvent("chat:addMessage", { args = {"^1Error", "Invalid pet name. Use /pets to see the list."} })
        return
    end

    spawnGiantPet(modelHash)
end, false)

function spawnGiantPet(model)
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)

    -- Remove old pet
    if currentPet and DoesEntityExist(currentPet) then
        DeleteEntity(currentPet)
    end

    -- Load Model
    RequestModel(model)
    while not HasModelLoaded(model) do
        Wait(0)
    end

    -- Spawn Pet
    currentPet = CreatePed(28, model, playerCoords.x + 2.0, playerCoords.y + 2.0, playerCoords.z, GetEntityHeading(playerPed), true, true)
    
    -- Make it friendly
    SetPedRelationshipGroupHash(currentPet, GetHashKey("PLAYER"))
    SetEntityInvincible(currentPet, true)
    SetBlockingOfNonTemporaryEvents(currentPet, true)

    -- Give instructions to follow (Increased offset for giant size)
    TaskFollowToOffsetOfEntity(currentPet, playerPed, 0.0, -15.0, 0.0, 5.0, -1, 10.0, true)

    TriggerEvent("chat:addMessage", {
        color = {0, 255, 0},
        args = {"Pet System", "Your Giant " .. model .. " has arrived!"}
    })
end

-- Tick to ensure it keeps following if it gets stuck
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(5000)
        if currentPet and DoesEntityExist(currentPet) then
            local playerPed = PlayerPedId()
            local distance = #(GetEntityCoords(playerPed) - GetEntityCoords(currentPet))
            
            if distance > 25.0 then
                TaskFollowToOffsetOfEntity(currentPet, playerPed, 0.0, -15.0, 0.0, 5.0, -1, 10.0, true)
            end
            
            -- If too far, teleport (Increased distances for giants)
            if distance > 150.0 then
                local coords = GetEntityCoords(playerPed)
                SetEntityCoords(currentPet, coords.x + 10.0, coords.y + 10.0, coords.z)
            end
        end
    end
end)
