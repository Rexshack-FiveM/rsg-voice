-- The server owns every voice channel, so clients cannot join or listen on their own.
local core = exports['rsg-core']
local zones, radios, calls = {}, {}, {} -- zones: routing bucket -> { channels (one per range), members }
local players = {} -- src -> { range, radio, call, talking, bucket }
local muted = {}

local function notify(src, msg, kind, icon) exports['rsg-core']:Notify(src, { description = msg, type = kind, icon = icon }) end

local function sync(src)
    local p = players[src]
    if not p then return TriggerClientEvent('rsg-voice:client:state', src, false) end
    TriggerClientEvent('rsg-voice:client:state', src,
        { range = p.range, radio = p.radio, call = p.call, muted = muted[src] == true })
end

-- Muted means "can hear, cannot speak".
-- Everyone is in every range channel of their routing bucket but only speaks in their chosen one,
-- so a whispering player still hears someone who is shouting.
local function applyMutes(src)
    local p = players[src]
    if not p then return end
    local m = muted[src] == true
    for i, channel in ipairs(zones[p.bucket].channels) do SetPlayerMutedInVoiceChannel(channel, src, m or i ~= p.range) end
    if p.radio ~= 0 then SetPlayerMutedInVoiceChannel(radios[p.radio].channel, src, m or not p.talking) end
    if p.call ~= 0 then SetPlayerMutedInVoiceChannel(calls[p.call].channel, src, m) end
end

-- Proximity channels exist once per routing bucket, so instances cannot hear each other.
local function enterZone(src)
    local p = players[src]
    p.bucket = GetPlayerRoutingBucket(src)
    local zone = zones[p.bucket]
    if not zone then
        zone = { channels = {}, members = {} }
        for i, r in ipairs(Config.Ranges) do zone.channels[i] = CreateVoiceChannel(1, r.distance + 0.0) end
        zones[p.bucket] = zone
    end
    zone.members[src] = true
    for _, channel in ipairs(zone.channels) do AddPlayerToVoiceChannel(channel, src) end
end

local function leaveZone(src)
    local bucket = players[src].bucket
    local zone = zones[bucket]
    zone.members[src] = nil
    for _, channel in ipairs(zone.channels) do RemovePlayerFromVoiceChannel(channel, src) end
    if not next(zone.members) then
        for _, channel in ipairs(zone.channels) do DeleteVoiceChannel(channel) end
        zones[bucket] = nil
    end
end

-- Radio and call groups: non-spatial channels, created on demand and deleted when empty.
local function join(list, id, src)
    local group = list[id]
    if not group then
        group = { channel = CreateVoiceChannel(0, 0.0), members = {} }
        list[id] = group
    end
    group.members[src] = true
    AddPlayerToVoiceChannel(group.channel, src)
end

local function leave(list, id, src)
    local group = list[id]
    if not group then return end
    group.members[src] = nil
    RemovePlayerFromVoiceChannel(group.channel, src)
    if not next(group.members) then
        DeleteVoiceChannel(group.channel)
        list[id] = nil
    end
end

local function talking(src, state)
    local p = players[src]
    if not p or p.radio == 0 or p.talking == state then return end
    p.talking = state
    applyMutes(src)
    for member in pairs(radios[p.radio].members) do
        if member ~= src then
            TriggerClientEvent('rsg-voice:client:radioTalker', member, src, state and GetPlayerName(src) or false)
        end
    end
end

local function canUse(src, freq)
    local job = core:GetJob(src) -- cheap: GetPlayerData copies the whole record and this runs on every push-to-talk press
    if not job then return false end
    for _, r in ipairs(Config.RestrictedRadio) do
        if freq >= r.from and freq <= r.to then return r.jobs[job.name] == true end
    end
    return true
end

local function setRadio(src, freq)
    local p = players[src]
    freq = math.tointeger(tonumber(freq))
    if not p or not freq or freq < 0 or freq > Config.MaxFrequency then return false end
    if freq ~= 0 and not canUse(src, freq) then return false end
    if freq == p.radio then return true end
    if p.radio ~= 0 then
        talking(src, false)
        leave(radios, p.radio, src)
    end
    local before = p.radio
    p.radio = freq
    if freq ~= 0 then join(radios, freq, src) end
    applyMutes(src)
    sync(src)
    if Config.LogRadio then
        core:Log('voice', 'radio', { src = src, title = freq == 0 and 'Left the radio' or 'Joined a radio frequency', fields = {
            { name = 'Frequency', value = freq == 0 and '-' or freq }, { name = 'Previous', value = before == 0 and '-' or before } } })
    end
    return true
end

local function setCall(src, id)
    local p = players[src]
    id = math.tointeger(tonumber(id))
    if not p or not id or id < 0 then return false end
    if id == p.call then return true end
    if p.call ~= 0 then leave(calls, p.call, src) end
    p.call = id
    if id ~= 0 then join(calls, id, src) end
    applyMutes(src)
    sync(src)
    return true
end

local function add(src)
    if players[src] then return end
    players[src] = { range = Config.DefaultRange, radio = 0, call = 0, talking = false }
    enterZone(src)
    applyMutes(src)
    sync(src)
end

local function remove(src)
    if not players[src] then return end
    setRadio(src, 0)
    setCall(src, 0)
    leaveZone(src)
    players[src] = nil
    sync(src)
end

-- There is no event for bucket changes, so check for them.
CreateThread(function()
    while true do
        Wait(Config.BucketCheck)
        for src, p in pairs(players) do
            if GetPlayerRoutingBucket(src) ~= p.bucket then
                leaveZone(src)
                enterZone(src)
                applyMutes(src)
            end
        end
    end
end)

-- Only logged-in characters get voice, so the character creator is silent.
AddEventHandler('rsg-core:server:playerLoaded', function(src) add(src) end)
AddEventHandler('rsg-core:server:playerUnloaded', function(src) remove(src) end)
-- Whoever leaves the police or ambulance job may not keep listening to their frequencies.
AddEventHandler('rsg-core:server:jobChanged', function(src)
    local p = players[src]
    if p and p.radio ~= 0 and not canUse(src, p.radio) and setRadio(src, 0) then notify(src, L('radio_left'), 'info') end
end)
AddEventHandler('playerDropped', function()
    muted[source] = nil -- server IDs are reused; rsg-core's unload handles the channels
end)

RegisterNetEvent('rsg-voice:server:ready', function()
    local src = source
    if players[src] then sync(src) elseif core:GetPlayerData(src) then add(src) end
end)

-- Clients are limited: a flood of these would make the server rebuild mutes and message radio members over and over.
local lastCycle, lastTalk = {}, {}
AddEventHandler('playerDropped', function() lastCycle[source], lastTalk[source] = nil, nil end)
AddEventHandler('rsg-core:server:playerUnloaded', function(src) lastCycle[src], lastTalk[src] = nil, nil end)

RegisterNetEvent('rsg-voice:server:cycleRange', function()
    local src = source
    local p = players[src]
    if not p then return end
    local now = GetGameTimer()
    if lastCycle[src] and now - lastCycle[src] < 250 then return end
    lastCycle[src] = now
    p.range = p.range % #Config.Ranges + 1
    applyMutes(src)
    sync(src)
end)

RegisterNetEvent('rsg-voice:server:radioTalk', function(state)
    local src = source
    local p = players[src]
    if not p or p.radio == 0 then return end
    -- Releasing the key is always accepted; pressing it at most 10 times a second.
    if state == true then
        local now = GetGameTimer()
        if lastTalk[src] and now - lastTalk[src] < 100 then return end
        lastTalk[src] = now
    end
    -- The job may have changed since joining.
    if not canUse(src, p.radio) then return setRadio(src, 0) end
    talking(src, state == true)
end)

RegisterCommand('radio', function(src, args)
    if src == 0 then return end
    local freq = math.tointeger(tonumber(args[1]))
    if not freq then return notify(src, L('usage', '/radio [0-' .. Config.MaxFrequency .. ']'), 'warn') end
    if not setRadio(src, freq) then
        if Config.LogRadioDenied and players[src] then
            core:Log('voice', 'radio_denied', { src = src, title = 'Radio frequency refused', level = 'warn', fields = { { name = 'Frequency', value = freq } } })
        end
        return notify(src, L('radio_denied', Config.MaxFrequency), 'error')
    end
    notify(src, freq == 0 and L('radio_left') or L('radio_joined', freq), freq == 0 and 'info' or 'success')
end, false)

local function setMuted(src, state)
    muted[src] = state == true or nil
    applyMutes(src)
    sync(src)
end

-- Ace restricted.
RegisterCommand('voicemute', function(src, args)
    local id = math.tointeger(tonumber(args[1]))
    local msg = L('usage', '/voicemute [id]')
    if id and players[id] then
        setMuted(id, not muted[id])
        msg = L(muted[id] and 'muted_player' or 'unmuted_player', id)
        if Config.LogMute then
            core:Log('voice', 'mute', { src = src > 0 and src or nil, target = id, title = muted[id] and 'Player voice muted' or 'Player voice unmuted', level = 'admin',
                text = src == 0 and 'Run from the server console.' or nil })
        end
    end
    if src == 0 then print(msg) else notify(src, msg, id and players[id] and 'success' or 'warn') end
end, true)

-- For other server resources. Phone scripts give both callers the same call id; 0 leaves.
exports('SetRadio', setRadio)
exports('SetCall', setCall)
exports('SetMuted', setMuted)

AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, id in ipairs(GetPlayers()) do
        local src = tonumber(id)
        if core:GetPlayerData(src) then add(src) end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, zone in pairs(zones) do
        for _, channel in ipairs(zone.channels) do DeleteVoiceChannel(channel) end
    end
    for _, list in ipairs({ radios, calls }) do
        for _, group in pairs(list) do DeleteVoiceChannel(group.channel) end
    end
end)
