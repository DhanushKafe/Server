-- job_recruitment/server/main.lua
-- Manages offer tokens, routes accept/decline, assigns jobs

local activeOffers = {}
-- Format: activeOffers[token] = { bossId, targetId, jobName, grade, jobType, gradeName }

local function generateToken()
    return tostring(math.random(100000, 999999)) .. '_' .. tostring(GetGameTimer())
end

-- ─────────────────────────────────────────────────────────────
-- SEND OFFER (called from police/ems/dealer server via export)
-- Any job boss triggers this to send an offer to a nearby player
-- ─────────────────────────────────────────────────────────────
RegisterNetEvent('job_recruitment:sendOffer')
AddEventHandler('job_recruitment:sendOffer', function(targetServerId, jobType, jobName, jobLabel, grade, gradeName)
    local src    = source
    local xBoss  = ESX.GetPlayerFromId(src)
    if not xBoss then return end

    local xTarget = ESX.GetPlayerFromId(tonumber(targetServerId))
    if not xTarget then
        xBoss.showNotification('~r~Player is not online or nearby!')
        return
    end

    -- Prevent double-offering same player
    for _, offer in pairs(activeOffers) do
        if offer.targetId == xTarget.source then
            xBoss.showNotification('~y~That player already has a pending offer!')
            return
        end
    end

    local token = generateToken()
    activeOffers[token] = {
        bossId    = src,
        targetId  = xTarget.source,
        jobName   = jobName,
        jobLabel  = jobLabel,
        grade     = grade,
        gradeName = gradeName,
        jobType   = jobType,
        bossName  = xBoss.getName()
    }

    -- Send T&C overlay to target player
    TriggerClientEvent('job_recruitment:receiveOffer', xTarget.source, {
        jobType    = jobType,
        jobLabel   = jobLabel,
        gradeName  = gradeName,
        grade      = grade,
        bossName   = xBoss.getName(),
        offerToken = token
    })

    xBoss.showNotification('~g~Employment offer sent to ~w~' .. xTarget.getName() .. '~g~. Waiting for their response...')

    -- Auto-expire after 120 seconds
    SetTimeout(120000, function()
        if activeOffers[token] then
            activeOffers[token] = nil
            TriggerClientEvent('esx:showNotification', src, '~y~The offer sent to ' .. xTarget.getName() .. ' has expired.')
        end
    end)
end)

-- ─────────────────────────────────────────────────────────────
-- ACCEPT
-- ─────────────────────────────────────────────────────────────
RegisterNetEvent('job_recruitment:processAccept')
AddEventHandler('job_recruitment:processAccept', function(token, signature)
    local src   = source
    local offer = activeOffers[token]
    if not offer then
        TriggerClientEvent('esx:showNotification', src, '~r~Offer expired or invalid.')
        return
    end

    if offer.targetId ~= src then
        TriggerClientEvent('esx:showNotification', src, '~r~Invalid offer token.')
        return
    end

    local xTarget = ESX.GetPlayerFromId(src)
    if not xTarget then return end

    -- Assign the job
    xTarget.setJob(offer.jobName, offer.grade)

    -- Log signature to console
    print(string.format(
        '^2[job_recruitment] %s accepted %s offer (Grade %d). Signature: "%s"^7',
        xTarget.getName(), offer.jobLabel, offer.grade, signature
    ))

    -- Notify both parties
    TriggerClientEvent('esx:showNotification', src,
        '~g~Congratulations! You have joined ~w~' .. offer.jobLabel .. '~g~ as ' .. offer.gradeName .. '.')

    if offer.bossId then
        TriggerClientEvent('esx:showNotification', offer.bossId,
            '~g~' .. xTarget.getName() .. ' ~w~has accepted the offer and joined as ' .. offer.gradeName .. '.')
    end

    activeOffers[token] = nil
end)

-- ─────────────────────────────────────────────────────────────
-- DECLINE
-- ─────────────────────────────────────────────────────────────
RegisterNetEvent('job_recruitment:processDecline')
AddEventHandler('job_recruitment:processDecline', function(token)
    local src   = source
    local offer = activeOffers[token]
    if not offer then return end

    if offer.targetId ~= src then return end

    local xTarget = ESX.GetPlayerFromId(src)

    if offer.bossId then
        local name = xTarget and xTarget.getName() or 'The player'
        TriggerClientEvent('esx:showNotification', offer.bossId,
            '~r~' .. name .. ' has declined your employment offer.')
    end

    activeOffers[token] = nil
end)

-- ─────────────────────────────────────────────────────────────
-- CLEANUP on player drop
-- ─────────────────────────────────────────────────────────────
AddEventHandler('playerDropped', function()
    local src = source
    for token, offer in pairs(activeOffers) do
        if offer.targetId == src or offer.bossId == src then
            activeOffers[token] = nil
        end
    end
end)
