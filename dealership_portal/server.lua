local ServerCatalog = {}
local SalesLedger = {}
local TotalSales = {}
local TotalRevenue = {}

-- Database Jobs & Grades Auto-initializer on startup for all configured dealerships
CreateThread(function()
    Wait(2000) -- Allow time for MySQL connection to be ready
    
    for dealId, data in pairs(Config.Dealerships) do
        local requiredJob = data.jobName
        
        local jobsToInit = {
            { name = requiredJob, label = data.label, isOffDuty = false },
            { name = "off" .. requiredJob, label = "Off-Duty " .. data.label, isOffDuty = true }
        }
        
        for _, jobData in ipairs(jobsToInit) do
            -- Check and auto-insert job
            MySQL.query('SELECT name FROM jobs WHERE name = ?', { jobData.name }, function(result)
                if not result or #result == 0 then
                    MySQL.insert('INSERT INTO jobs (name, label) VALUES (?, ?)', { jobData.name, jobData.label }, function(id)
                        print("^2[dealership_portal] Auto-initialized job '" .. jobData.name .. "' inside database jobs table.^7")
                    end)
                end
            end)

            -- Check and auto-insert job grades
            local grades = {
                { grade = 0, name = "recruit", label = "Recruit", salary = jobData.isOffDuty and 0 or 100 },
                { grade = 1, name = "salesman", label = "Salesman", salary = jobData.isOffDuty and 0 or 200 },
                { grade = 2, name = "boss", label = "Boss", salary = jobData.isOffDuty and 0 or 350 }
            }
            
            for i = 1, #grades do
                local g = grades[i]
                MySQL.query('SELECT id FROM job_grades WHERE job_name = ? AND grade = ?', { jobData.name, g.grade }, function(result)
                    if not result or #result == 0 then
                        MySQL.insert('INSERT INTO job_grades (job_name, grade, name, label, salary, skin_male, skin_female) VALUES (?, ?, ?, ?, ?, "{}", "{}")', {
                            jobData.name, g.grade, g.name, g.label, g.salary
                        }, function(id)
                            print("^2[dealership_portal] Auto-initialized grade '" .. g.name .. "' for job '" .. jobData.name .. "' (Salary: " .. g.salary .. ").^7")
                        end)
                    end
                end)
            end
        end
    end
end)

-- Initialize Server Catalogs and Telemetry structures
CreateThread(function()
    for dealId, data in pairs(Config.Dealerships) do
        ServerCatalog[dealId] = {}
        SalesLedger[dealId] = {}
        TotalSales[dealId] = 0
        TotalRevenue[dealId] = 0
        
        for i = 1, #data.vehicles do
            table.insert(ServerCatalog[dealId], {
                model = data.vehicles[i].model,
                name = data.vehicles[i].name,
                brand = data.vehicles[i].brand,
                category = data.vehicles[i].category,
                price = data.vehicles[i].price,
                specs = data.vehicles[i].specs,
                description = data.vehicles[i].description
            })
        end
    end
end)

-- Helper: Generate random 8-character unique license plates
local function GenerateUniquePlate(cb)
    local tempPlate = ""
    local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    local numbers = "0123456789"
    
    for i = 1, 3 do
        local rand = math.random(1, #letters)
        tempPlate = tempPlate .. string.sub(letters, rand, rand)
    end
    tempPlate = tempPlate .. " "
    for i = 1, 3 do
        local rand = math.random(1, #numbers)
        tempPlate = tempPlate .. string.sub(numbers, rand, rand)
    end
    for i = 1, 1 do
        local rand = math.random(1, #letters)
        tempPlate = tempPlate .. string.sub(letters, rand, rand)
    end
    
    MySQL.scalar('SELECT 1 FROM owned_vehicles WHERE plate = ?', {tempPlate}, function(result)
        if result then
            GenerateUniquePlate(cb) -- Regenerate if plate exists
        else
            cb(tempPlate)
        end
    end)
end

-- Server Callbacks
ESX.RegisterServerCallback('dealership_portal:getVehicles', function(source, cb, dealershipId)
    cb(ServerCatalog[dealershipId] or {})
end)

-- Access permission check filtered by active Dealership job config
ESX.RegisterServerCallback('dealership_portal:checkDealerAccess', function(source, cb, dealershipId)
    local xPlayer = GetPlayerFromId(source)
    if not xPlayer or not Config.Dealerships[dealershipId] then
        cb({ access = false, isBoss = false })
        return
    end
    
    local requiredJob = Config.Dealerships[dealershipId].jobName
    local offJob = "off" .. requiredJob
    local isDealer = xPlayer.job and xPlayer.job.name == requiredJob
    local isOffDuty = xPlayer.job and xPlayer.job.name == offJob
    local isAdmin = xPlayer.getGroup() == "admin" or xPlayer.getGroup() == "superadmin"
    local isBoss = isAdmin or (isDealer and xPlayer.job.grade_name == "boss")
    
    if isOffDuty then
        cb({
            access = false,
            isBoss = false,
            isOffDuty = true
        })
        return
    end
    
    cb({
        access = isDealer or isAdmin,
        isBoss = isBoss
    })
end)

ESX.RegisterServerCallback('dealership_portal:getDealerData', function(source, cb, dealershipId)
    local data = {
        vehicles = ServerCatalog[dealershipId] or {},
        stats = {
            totalSold = TotalSales[dealershipId] or 0,
            totalRevenue = TotalRevenue[dealershipId] or 0
        },
        ledger = SalesLedger[dealershipId] or {}
    }
    cb(data)
end)

ESX.RegisterServerCallback('dealership_portal:getNearbyPlayerNames', function(source, cb, serverIds)
    local players = {}
    for i = 1, #serverIds do
        local targetId = tonumber(serverIds[i])
        local xTarget = ESX.GetPlayerFromId(targetId)
        if xTarget then
            table.insert(players, {
                id = targetId,
                name = xTarget.getName()
            })
        end
    end
    cb(players)
end)

-- Price updater from Catalog dashboard (writes to memory catalog)
RegisterServerEvent('dealership_portal:updatePrice')
AddEventHandler('dealership_portal:updatePrice', function(dealershipId, model, newPrice)
    if ServerCatalog[dealershipId] then
        for i = 1, #ServerCatalog[dealershipId] do
            if ServerCatalog[dealershipId][i].model == model then
                ServerCatalog[dealershipId][i].price = newPrice
                break
            end
        end
    end
end)

-- Buy Showroom Vehicle directly
RegisterServerEvent('dealership_portal:buyVehicle')
AddEventHandler('dealership_portal:buyVehicle', function(dealershipId, model)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer or not ServerCatalog[dealershipId] then return end
    
    local vehicleData = nil
    for i = 1, #ServerCatalog[dealershipId] do
        if ServerCatalog[dealershipId][i].model == model then
            vehicleData = ServerCatalog[dealershipId][i]
            break
        end
    end
    
    if not vehicleData then return end
    local price = vehicleData.price
    
    local paymentMethod = nil
    if xPlayer.getAccount('money').money >= price then
        paymentMethod = 'money'
    elseif xPlayer.getAccount('bank').money >= price then
        paymentMethod = 'bank'
    end
    
    if not paymentMethod then
        TriggerClientEvent('esx:showNotification', src, "~r~You cannot afford this vehicle!")
        return
    end
    
    xPlayer.removeAccountMoney(paymentMethod, price)
    
    GenerateUniquePlate(function(plate)
        local vehicleJSON = json.encode({
            model = model,
            plate = plate
        })
        
        MySQL.insert('INSERT INTO owned_vehicles (owner, plate, vehicle, type, stored, parking) VALUES (?, ?, ?, ?, ?, ?)', {
            xPlayer.identifier,
            plate,
            vehicleJSON,
            'car',
            1,
            'VespucciBoulevard'
        }, function(insertId)
            TotalSales[dealershipId] = TotalSales[dealershipId] + 1
            TotalRevenue[dealershipId] = TotalRevenue[dealershipId] + price
            
            table.insert(SalesLedger[dealershipId], 1, {
                buyer = xPlayer.getName(),
                brand = vehicleData.brand,
                name = vehicleData.name,
                plate = plate,
                price = price
            })
            
            TriggerClientEvent('dealership_portal:spawnBoughtVehicle', src, model, plate, nil, dealershipId)
        end)
    end)
end)

-- Forward sales offer from Dealer to nearby Buyer customer
RegisterServerEvent('dealership_portal:sendSalesOffer')
AddEventHandler('dealership_portal:sendSalesOffer', function(dealershipId, targetId, model, colorId, price)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local xTarget = ESX.GetPlayerFromId(tonumber(targetId))
    
    if not xPlayer or not xTarget or not ServerCatalog[dealershipId] then return end
    
    local vehicleData = nil
    for i = 1, #ServerCatalog[dealershipId] do
        if ServerCatalog[dealershipId][i].model == model then
            vehicleData = ServerCatalog[dealershipId][i]
            break
        end
    end
    
    if not vehicleData then return end
    
    TriggerClientEvent('dealership_portal:receiveSalesOffer', xTarget.source, {
        dealershipId = dealershipId,
        dealerId = src,
        dealerName = xPlayer.getName(),
        model = model,
        brand = vehicleData.brand,
        name = vehicleData.name,
        colorId = tonumber(colorId),
        price = tonumber(price)
    })
end)

-- Process customized contract agreement
RegisterServerEvent('dealership_portal:processSalesOffer')
AddEventHandler('dealership_portal:processSalesOffer', function(offerData, paymentMethod, signature)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local dealerId = tonumber(offerData.dealerId)
    local xDealer = ESX.GetPlayerFromId(dealerId)
    local dealershipId = offerData.dealershipId
    
    if not xPlayer or not ServerCatalog[dealershipId] then return end
    local price = tonumber(offerData.price)
    
    if not signature or signature == "" then
        TriggerClientEvent('esx:showNotification', src, "~r~You must sign the contract!")
        return
    end
    
    local accountBalance = xPlayer.getAccount(paymentMethod).money
    if accountBalance < price then
        TriggerClientEvent('esx:showNotification', src, "~r~Insufficient funds in your " .. paymentMethod .. " account!")
        if xDealer then
            TriggerClientEvent('esx:showNotification', xDealer.source, "~r~Transaction failed: " .. xPlayer.getName() .. " has insufficient funds.")
        end
        return
    end
    
    xPlayer.removeAccountMoney(paymentMethod, price)
    
    GenerateUniquePlate(function(plate)
        local vehicleJSON = json.encode({
            model = offerData.model,
            plate = plate
        })
        
        MySQL.insert('INSERT INTO owned_vehicles (owner, plate, vehicle, type, stored, parking) VALUES (?, ?, ?, ?, ?, ?)', {
            xPlayer.identifier,
            plate,
            vehicleJSON,
            'car',
            1,
            'VespucciBoulevard'
        }, function(insertId)
            TotalSales[dealershipId] = TotalSales[dealershipId] + 1
            TotalRevenue[dealershipId] = TotalRevenue[dealershipId] + price
            
            table.insert(SalesLedger[dealershipId], 1, {
                buyer = xPlayer.getName(),
                brand = offerData.brand,
                name = offerData.name,
                plate = plate,
                price = price
            })
            
            TriggerClientEvent('dealership_portal:spawnBoughtVehicle', src, offerData.model, plate, offerData.colorId, dealershipId)
            
            TriggerClientEvent('esx:showNotification', src, "~g~Purchase successful! Vehicle spawned.")
            if xDealer then
                TriggerClientEvent('esx:showNotification', xDealer.source, "~g~Sale contract finalized! Vehicle spawned for " .. xPlayer.getName())
            end
        end)
    end)
end)

-- Decline custom sales offer
RegisterServerEvent('dealership_portal:denySalesOffer')
AddEventHandler('dealership_portal:denySalesOffer', function(offerData)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local dealerId = tonumber(offerData.dealerId)
    local xDealer = ESX.GetPlayerFromId(dealerId)
    
    if xDealer then
        TriggerClientEvent('esx:showNotification', xDealer.source, "~r~Offer declined: " .. (xPlayer and xPlayer.getName() or "Customer") .. " rejected the sales proposal.")
    end
end)

-- Boss HR worker management actions (scoped to active Dealership job grade)
RegisterServerEvent('dealership_portal:bossAction')
AddEventHandler('dealership_portal:bossAction', function(dealershipId, action, targetId)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer or not Config.Dealerships[dealershipId] then return end
    
    local requiredJob = Config.Dealerships[dealershipId].jobName
    local isAdmin = xPlayer.getGroup() == "admin" or xPlayer.getGroup() == "superadmin"
    local isBoss = isAdmin or (xPlayer.job and xPlayer.job.name == requiredJob and xPlayer.job.grade_name == "boss")
    
    if not isBoss then
        TriggerClientEvent('esx:showNotification', src, "~r~You do not have Boss privileges for this dealership!")
        return
    end
    
    local targetIdNum = tonumber(targetId)
    local xTarget = ESX.GetPlayerFromId(targetIdNum)
    if not xTarget then
        TriggerClientEvent('esx:showNotification', src, "~r~Target player is not online!")
        return
    end
    
    if action == "hire" then
        xTarget.setJob(requiredJob, 0) -- Recruit
        TriggerClientEvent('esx:showNotification', src, "Successfully hired " .. xTarget.getName() .. " as Recruit.")
        TriggerClientEvent('esx:showNotification', xTarget.source, "You have been hired as a " .. Config.Dealerships[dealershipId].label .. " Recruit!")
    elseif action == "promote" then
        if xTarget.job and xTarget.job.name == requiredJob then
            local currentGrade = xTarget.job.grade
            if currentGrade == 0 then
                xTarget.setJob(requiredJob, 1) -- Salesman
                TriggerClientEvent('esx:showNotification', src, "Successfully promoted " .. xTarget.getName() .. " to Salesman.")
                TriggerClientEvent('esx:showNotification', xTarget.source, "You have been promoted to Salesman!")
            else
                TriggerClientEvent('esx:showNotification', src, "~r~Cannot promote beyond Salesman. Boss grade can only be assigned by Admin!")
            end
        else
            TriggerClientEvent('esx:showNotification', src, "~r~Target player is not an employee of this dealership!")
        end
    elseif action == "fire" then
        if xTarget.job and xTarget.job.name == requiredJob then
            if xTarget.job.grade_name == "boss" and not isAdmin then
                TriggerClientEvent('esx:showNotification', src, "~r~You cannot fire another Boss!")
                return
            end
            xTarget.setJob("unemployed", 0)
            TriggerClientEvent('esx:showNotification', src, "Successfully dismissed " .. xTarget.getName() .. ".")
            TriggerClientEvent('esx:showNotification', xTarget.source, "You have been let go from your dealership job.")
        else
            TriggerClientEvent('esx:showNotification', src, "~r~Target player is not an employee of this dealership!")
        end
    end
end)

-- Duty Toggle Event
RegisterServerEvent('dealership_portal:toggleDuty')
AddEventHandler('dealership_portal:toggleDuty', function(dealershipId)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer or not Config.Dealerships[dealershipId] then return end
    
    local requiredJob = Config.Dealerships[dealershipId].jobName
    local offJob = "off" .. requiredJob
    local currentJobName = xPlayer.job.name
    local currentGrade = xPlayer.job.grade
    
    if currentJobName == requiredJob then
        xPlayer.setJob(offJob, currentGrade)
        TriggerClientEvent('esx:showNotification', src, "~y~You went off-duty.")
    elseif currentJobName == offJob then
        xPlayer.setJob(requiredJob, currentGrade)
        TriggerClientEvent('esx:showNotification', src, "~g~You went on-duty.")
    else
        TriggerClientEvent('esx:showNotification', src, "~r~You do not work at this dealership!")
    end
end)


RegisterServerEvent('dealership_portal:updateVehicleProperties')
AddEventHandler('dealership_portal:updateVehicleProperties', function(plate, vehicleProps)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return end
    
    MySQL.update('UPDATE owned_vehicles SET vehicle = ? WHERE plate = ? AND owner = ?', {
        json.encode(vehicleProps),
        plate,
        xPlayer.identifier
    })
end)


