local ESX = exports['es_extended']:getSharedObject()
local IsChaosActive = false

RegisterCommand('chaos', function(source, args, rawCommand)
    if source == 0 or IsPlayerAdmin(source) then
        IsChaosActive = not IsChaosActive
        TriggerClientEvent('streamer_tools:syncChaos', -1, IsChaosActive)
        
        if IsChaosActive then
            print("^1Chaos Event STARTED by " .. GetPlayerName(source) .. "^7")
            TriggerClientEvent('chat:addMessage', -1, {
                color = { 255, 0, 0},
                multiline = true,
                args = {"SYSTEM", "CHAOS HAS BEEN UNLEASHED! Prepare for the unexpected..."}
            })
        else
            print("^2Chaos Event STOPPED^7")
            TriggerClientEvent('chat:addMessage', -1, {
                color = { 0, 255, 0},
                multiline = true,
                args = {"SYSTEM", "The chaos has subsided. For now."}
            })
        end
    else
        print("Unauthorized access to /chaos by " .. GetPlayerName(source))
    end
end, false)

function IsPlayerAdmin(src)
    if src == 0 then return true end
    local xPlayer = ESX.GetPlayerFromId(src)
    if xPlayer then
        local group = xPlayer.getGroup()
        return group == 'admin' or group == 'superadmin'
    end
    return IsPlayerAceAllowed(src, "command")
end
