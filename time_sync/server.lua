local ESX = exports['es_extended']:getSharedObject()
local CurrentWeather = "EXTRASUNNY"
local BaseTime = 0
local TimeOffset = 0
local FreezeTime = false
local FreezeWeather = false

-- Change this to your preferred default time
local defaultHour = 12
local defaultMinute = 0

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(2000) -- Update time every 2 seconds
        if not FreezeTime then
            BaseTime = BaseTime + 1
        end
    end
end)

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(10000) -- Sync with clients every 10 seconds
        TriggerClientEvent('time_sync:updateTime', -1, BaseTime, TimeOffset, FreezeTime)
        TriggerClientEvent('time_sync:updateWeather', -1, CurrentWeather, FreezeWeather)
    end
end)

-- On player join
RegisterNetEvent('esx:playerLoaded')
AddEventHandler('esx:playerLoaded', function(playerId, xPlayer)
    TriggerClientEvent('time_sync:updateTime', playerId, BaseTime, TimeOffset, FreezeTime)
    TriggerClientEvent('time_sync:updateWeather', playerId, CurrentWeather, FreezeWeather)
end)

-- Commands
RegisterCommand('time', function(source, args, rawCommand)
    if source == 0 or IsPlayerAdmin(source) then
        if args[1] and args[2] then
            local hour = tonumber(args[1])
            local minute = tonumber(args[2])
            if hour and minute then
                local newTime = (hour * 60) + minute
                -- Reset BaseTime and set shift
                BaseTime = newTime
                TimeOffset = 0
                TriggerClientEvent('time_sync:updateTime', -1, BaseTime, TimeOffset, FreezeTime)
                print("Time set to " .. hour .. ":" .. minute)
            end
        end
    end
end, false)

local ValidWeatherTypes = {
    "EXTRASUNNY", "CLEAR", "NEUTRAL", "SMOG", "FOGGY", "OVERCAST", "CLOUDS", "CLEARING", "RAIN", "THUNDER", "SNOW", "BLIZZARD", "SNOWLIGHT", "XMAS", "HALLOWEEN"
}

RegisterCommand('weather', function(source, args, rawCommand)
    if source == 0 or IsPlayerAdmin(source) then
        if args[1] then
            local weatherType = string.upper(args[1])
            local isValid = false
            for _, v in ipairs(ValidWeatherTypes) do
                if v == weatherType then
                    isValid = true
                    break
                end
            end

            if isValid then
                CurrentWeather = weatherType
                TriggerClientEvent('time_sync:updateWeather', -1, CurrentWeather, FreezeWeather)
                print("Weather set to " .. CurrentWeather)
                if source ~= 0 then
                    TriggerClientEvent('esx:showNotification', source, 'Weather set to: ' .. CurrentWeather)
                end
            else
                if source ~= 0 then
                    TriggerClientEvent('esx:showNotification', source, 'Invalid weather type! Valid: ' .. table.concat(ValidWeatherTypes, ", "))
                else
                    print("Invalid weather type! Valid: " .. table.concat(ValidWeatherTypes, ", "))
                end
            end
        end
    end
end, false)

RegisterCommand('freezetime', function(source, args, rawCommand)
    if source == 0 or IsPlayerAdmin(source) then
        FreezeTime = not FreezeTime
        TriggerClientEvent('time_sync:updateTime', -1, BaseTime, TimeOffset, FreezeTime)
        print("Freeze time: " .. tostring(FreezeTime))
    end
end, false)

RegisterCommand('freezeweather', function(source, args, rawCommand)
    if source == 0 or IsPlayerAdmin(source) then
        FreezeWeather = not FreezeWeather
        TriggerClientEvent('time_sync:updateWeather', -1, CurrentWeather, FreezeWeather)
        print("Freeze weather: " .. tostring(FreezeWeather))
    end
end, false)

function IsPlayerAdmin(src)
    if src == 0 then return true end -- Server console
    local xPlayer = ESX.GetPlayerFromId(src)
    if xPlayer then
        local group = xPlayer.getGroup()
        if group == 'admin' or group == 'superadmin' then
            return true
        end
    end
    return IsPlayerAceAllowed(src, "command")
end
