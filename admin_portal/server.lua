local ESX = exports['es_extended']:getSharedObject()

-- Server Callback to verify if player is admin
ESX.RegisterServerCallback('admin_portal:checkAdmin', function(source, cb)
    local xPlayer = ESX.GetPlayerFromId(source)
    if xPlayer then
        local group = xPlayer.getGroup()
        cb(group == 'admin' or group == 'superadmin')
    else
        cb(false)
    end
end)

-- Server Event to give cash to self
RegisterNetEvent('admin_portal:giveCash', function(amount)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return end

    -- Verify admin group again for security
    local group = xPlayer.getGroup()
    if group == 'admin' or group == 'superadmin' then
        xPlayer.addAccountMoney('money', amount)
        TriggerClientEvent('esx:showNotification', src, '~g~Admin: Added $' .. amount .. ' cash.')
    else
        print(("[^1WARNING^7] Unauthorized giveCash request from %s"):format(xPlayer.getName()))
    end
end)

-- Server Event to set job for self
RegisterNetEvent('admin_portal:setJob', function(job, grade)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return end

    -- Verify admin group again for security
    local group = xPlayer.getGroup()
    if group == 'admin' or group == 'superadmin' then
        if ESX.DoesJobExist(job, grade) then
            xPlayer.setJob(job, grade)
            TriggerClientEvent('esx:showNotification', src, '~g~Admin: Job set to ' .. job .. ' (Grade ' .. grade .. ')')
        else
            TriggerClientEvent('esx:showNotification', src, '~r~Admin: Job or grade does not exist!')
        end
    else
        print(("[^1WARNING^7] Unauthorized setJob request from %s"):format(xPlayer.getName()))
    end
end)

-- Command to open the portal
ESX.RegisterCommand('admin_portal', {'admin', 'superadmin'}, function(xPlayer, args, showError)
    if xPlayer then
        TriggerClientEvent('admin_portal:open', xPlayer.source)
    end
end, false, {help = 'Open the Custom Addon Testing Dashboard'})
