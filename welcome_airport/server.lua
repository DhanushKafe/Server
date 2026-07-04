local ESX = exports['es_extended']:getSharedObject()

-- Initialize claims table on startup
MySQL.ready(function()
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS airport_welcome_claims (
            identifier VARCHAR(60) PRIMARY KEY,
            claimed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    ]], {}, function(result)
        -- Register default starter items in the items table if they don't exist
        local defaultItems = {
            { name = "bread", label = "Bread", weight = 1 },
            { name = "water", label = "Water", weight = 1 },
            { name = "phone", label = "Cellphone", weight = 0 },
            { name = "idcard", label = "ID Card", weight = 0 }
        }
        for _, item in ipairs(defaultItems) do
            MySQL.query("INSERT IGNORE INTO items (name, label, weight) VALUES (?, ?, ?)", { item.name, item.label, item.weight })
        end
        print("^2[Welcome Airport] Database items registered & claims table verified.^7")
    end)
end)

-- Server callback to check if player already claimed the pack
ESX.RegisterServerCallback('welcome_airport:checkClaim', function(source, cb)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then
        cb(false)
        return
    end

    local identifier = xPlayer.getIdentifier()
    MySQL.scalar('SELECT 1 FROM airport_welcome_claims WHERE identifier = ?', { identifier }, function(result)
        if result then
            cb(true) -- Already claimed
        else
            cb(false) -- Not claimed yet
        end
    end)
end)

-- Event to claim starter pack securely
RegisterNetEvent('welcome_airport:claimPack', function()
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return end

    local identifier = xPlayer.getIdentifier()

    -- Check database again to prevent exploitation
    MySQL.scalar('SELECT 1 FROM airport_welcome_claims WHERE identifier = ?', { identifier }, function(result)
        if result then
            TriggerClientEvent('esx:showNotification', src, '~r~You have already claimed your starter pack!')
        else
            -- Insert claim into database
            MySQL.insert('INSERT INTO airport_welcome_claims (identifier) VALUES (?)', { identifier }, function(id)
                -- Add starter money ($50,000 Cash)
                xPlayer.addAccountMoney('money', 50000)
                
                -- Add starter items
                xPlayer.addInventoryItem('phone', 1)
                xPlayer.addInventoryItem('bread', 20)
                xPlayer.addInventoryItem('water', 20)
                xPlayer.addInventoryItem('idcard', 1)
                
                TriggerClientEvent('esx:showNotification', src, '~g~Starter pack claimed! Received $50,000 cash, Cellphone, Food, Water & ID Card.')
                TriggerClientEvent('welcome_airport:claimSuccess', src)
            end)
        end
    end)
end)

-- Auto-restore ID Card if player doesn't have it when loading into the city
AddEventHandler('esx:playerLoaded', function(playerId, xPlayer)
    if xPlayer then
        local idcard = xPlayer.getInventoryItem('idcard')
        if not idcard or idcard.count == 0 then
            xPlayer.addInventoryItem('idcard', 1)
            SetTimeout(5000, function()
                TriggerClientEvent('esx:showNotification', playerId, '~y~An ID Card was placed back into your inventory since it was missing.')
            end)
        end
    end
end)

-- Server callback to process vehicle rental payment
ESX.RegisterServerCallback('welcome_airport:rentVehicle', function(source, cb, price)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then
        cb(false)
        return
    end

    local cash = xPlayer.getMoney()
    if cash >= price then
        xPlayer.removeMoney(price)
        cb(true)
    else
        cb(false)
    end
end)


