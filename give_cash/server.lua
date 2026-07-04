local ESX = nil

TriggerEvent('esx:getSharedObject', function(obj) ESX = obj end)

if not ESX then
    ESX = exports["es_extended"]:getSharedObject()
end

if ESX then
    print("^2[Give Cash] ESX Object found!^7")
else
    print("^1[Give Cash] ERROR: ESX Object NOT found!^7")
end

-- Command to give yourself money: /giveme [amount]
ESX.RegisterCommand('giveme', 'admin', function(xPlayer, args, showError)
    local amount = args.amount
    if amount > 0 then
        xPlayer.addAccountMoney('money', amount)
        xPlayer.showNotification("You received ^2$" .. amount .. "^0 in cash!")
    end
end, true, {help = 'Give yourself cash', validate = true, arguments = {
    {name = 'amount', help = 'Amount of money', type = 'number'}
}})

-- Command to give someone else money: /givecash [id] [amount]
ESX.RegisterCommand('givecash', 'admin', function(xPlayer, args, showError)
    local targetXPlayer = args.playerId
    local amount = args.amount

    if targetXPlayer and amount > 0 then
        targetXPlayer.addAccountMoney('money', amount)
        xPlayer.showNotification("You gave ^2$" .. amount .. "^0 to ^3" .. targetXPlayer.name .. "^0")
        targetXPlayer.showNotification("You received ^2$" .. amount .. "^0 from ^3Admin^0")
    else
        xPlayer.showNotification("^1Invalid player ID or amount!^0")
    end
end, true, {help = 'Give money to a player (Admin Only)', validate = true, arguments = {
    {name = 'playerId', help = 'Player ID', type = 'player'},
    {name = 'amount', help = 'Amount of money', type = 'number'}
}})

ESX.RegisterServerCallback('helper:isAdmin', function(source, cb)
    local xPlayer = ESX.GetPlayerFromId(source)
    if xPlayer then
        local group = xPlayer.getGroup()
        cb(group == 'admin' or group == 'superadmin')
    else
        cb(false)
    end
end)
