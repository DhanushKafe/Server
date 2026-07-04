-- job_recruitment/client/main.lua
-- Handles showing the T&C overlay on the TARGET employee's screen

local offerActive = false

-- ─────────────────────────────────────────────────────────────
-- RECEIVE OFFER (triggered by the server for the target player)
-- ─────────────────────────────────────────────────────────────
RegisterNetEvent('job_recruitment:receiveOffer')
AddEventHandler('job_recruitment:receiveOffer', function(offerPayload)
    if offerActive then return end -- Don't stack offers
    offerActive = true

    SendNUIMessage({
        action     = 'showOffer',
        jobType    = offerPayload.jobType,
        jobLabel   = offerPayload.jobLabel,
        gradeName  = offerPayload.gradeName,
        grade      = offerPayload.grade,
        bossName   = offerPayload.bossName,
        offerToken = offerPayload.offerToken
    })
    SetNuiFocus(true, true)
end)

-- ─────────────────────────────────────────────────────────────
-- ACCEPT
-- ─────────────────────────────────────────────────────────────
RegisterNUICallback('acceptOffer', function(data, cb)
    SetNuiFocus(false, false)
    offerActive = false
    TriggerServerEvent('job_recruitment:processAccept', data.offerToken, data.signature)
    cb('ok')
end)

-- ─────────────────────────────────────────────────────────────
-- DECLINE
-- ─────────────────────────────────────────────────────────────
RegisterNUICallback('declineOffer', function(data, cb)
    SetNuiFocus(false, false)
    offerActive = false
    TriggerServerEvent('job_recruitment:processDecline', data.offerToken)
    cb('ok')
end)

-- ─────────────────────────────────────────────────────────────
-- CLOSE (auto-close after confirm screen)
-- ─────────────────────────────────────────────────────────────
RegisterNUICallback('closeUI', function(data, cb)
    SetNuiFocus(false, false)
    offerActive = false
    cb('ok')
end)

-- ─────────────────────────────────────────────────────────────
-- BOSS: Get Nearby Players (called from any job dashboard)
-- ─────────────────────────────────────────────────────────────
RegisterNetEvent('job_recruitment:getNearbyPlayersResult')
-- This event fires back to a job resource's client-side handler

-- Export so other resources can call this
exports('getNearbyPlayers', function(maxDistance)
    maxDistance = maxDistance or 30.0
    local ped     = PlayerPedId()
    local coords  = GetEntityCoords(ped)
    local players = GetActivePlayers()
    local result  = {}

    for _, player in ipairs(players) do
        local targetPed = GetPlayerPed(player)
        if targetPed ~= ped then
            local targetCoords = GetEntityCoords(targetPed)
            local dist = #(coords - targetCoords)
            if dist <= maxDistance then
                table.insert(result, {
                    serverId = GetPlayerServerId(player),
                    name     = GetPlayerName(player),
                    distance = math.floor(dist * 10) / 10
                })
            end
        end
    end

    -- Sort by distance
    table.sort(result, function(a, b) return a.distance < b.distance end)
    return result
end)
