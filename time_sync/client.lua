local CurrentWeather = "EXTRASUNNY"
local LastWeather = "EXTRASUNNY"
local BaseTime = 0
local TimeOffset = 0
local FreezeTime = false
local FreezeWeather = false

RegisterNetEvent('time_sync:updateTime')
AddEventHandler('time_sync:updateTime', function(baseTime, timeOffset, freezeTime)
    BaseTime = baseTime
    TimeOffset = timeOffset
    FreezeTime = freezeTime
end)

RegisterNetEvent('time_sync:updateWeather')
AddEventHandler('time_sync:updateWeather', function(weather, freezeWeather)
    CurrentWeather = weather
    FreezeWeather = freezeWeather
end)

Citizen.CreateThread(function()
    while true do
        if not FreezeTime then
            local hour = math.floor(((BaseTime + TimeOffset) / 60) % 24)
            local minute = math.floor((BaseTime + TimeOffset) % 60)
            NetworkOverrideClockTime(hour, minute, 0)
            BaseTime = BaseTime + 1
        else
            local hour = math.floor(((BaseTime + TimeOffset) / 60) % 24)
            local minute = math.floor((BaseTime + TimeOffset) % 60)
            NetworkOverrideClockTime(hour, minute, 0)
        end
        Citizen.Wait(2000)
    end
end)

Citizen.CreateThread(function()
    while true do
        if LastWeather ~= CurrentWeather then
            SetWeatherTypeOverTime(CurrentWeather, 15.0)
            LastWeather = CurrentWeather
            Citizen.Wait(15000)
            -- Crucial explicitly set after transition so networked game accepts it
            SetWeatherTypePersist(CurrentWeather)
            SetWeatherTypeNow(CurrentWeather)
            SetWeatherTypeNowPersist(CurrentWeather)
        end
        
        Citizen.Wait(1000)
        
        if FreezeWeather then
            SetWeatherTypePersist(CurrentWeather)
            SetWeatherTypeNow(CurrentWeather)
            SetWeatherTypeNowPersist(CurrentWeather)
        end

        if CurrentWeather == 'XMAS' then
            SetForceVehicleTrails(true)
            SetForcePedFootstepsTracks(true)
        else
            SetForceVehicleTrails(false)
            SetForcePedFootstepsTracks(false)
        end
    end
end)
