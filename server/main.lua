-- The server owns every voice channel, so clients cannot join or listen on their own.
local core = exports['rsg-core']
local ranges, radios, calls = {}, {}, {}
local players = {} -- src -> { range, radio, call, talking }
local muted = {}

for i, r in ipairs(Config.Ranges) do ranges[i] = CreateVoiceChannel(1, r.distance + 0.0) end

local function notify(src, msg) TriggerClientEvent('rsg-core:client:notify', src, msg) end

local function sync(src)
    local p = players[src]
    if not p then return TriggerClientEvent('rsg-voice:client:state', src, false) end
    TriggerClientEvent('rsg-voice:client:state', src,
        { range = p.range, radio = p.radio, call = p.call, muted = muted[src] == true })
end

-- Muted means "can hear, cannot speak".
-- Everyone is in every range channel but only speaks in their chosen one,
-- so a whispering player still hears someone who is shouting.
local function applyMutes(src)
    local p = players[src]
    if not p then return end
    local m = muted[src] == true
    for i, channel in ipairs(ranges) do SetPlayerMutedInVoiceChannel(channel, src, m or i ~= p.range) end
    if p.radio ~= 0 then SetPlayerMutedInVoiceChannel(radios[p.radio].channel, src, m or not p.talking) end
    if p.call ~= 0 then SetPlayerMutedInVoiceChannel(calls[p.call].channel, src, m) end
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
    local data = core:GetPlayerData(src)
    if not data then return false end
    for _, r in ipairs(Config.RestrictedRadio) do
        if freq >= r.from and freq <= r.to then return r.jobs[data.job.name] == true end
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
    p.radio = freq
    if freq ~= 0 then join(radios, freq, src) end
    applyMutes(src)
    sync(src)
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
    for _, channel in ipairs(ranges) do AddPlayerToVoiceChannel(channel, src) end
    applyMutes(src)
    sync(src)
end

local function remove(src)
    if not players[src] then return end
    setRadio(src, 0)
    setCall(src, 0)
    for _, channel in ipairs(ranges) do RemovePlayerFromVoiceChannel(channel, src) end
    players[src] = nil
    sync(src)
end

-- Only logged-in characters get voice, so the character creator is silent.
AddEventHandler('rsg-core:server:playerLoaded', function(src) add(src) end)
AddEventHandler('rsg-core:server:playerUnloaded', function(src) remove(src) end)
AddEventHandler('playerDropped', function()
    muted[source] = nil -- server IDs are reused; rsg-core's unload handles the channels
end)

RegisterNetEvent('rsg-voice:server:ready', function()
    local src = source
    if players[src] then sync(src) elseif core:GetPlayerData(src) then add(src) end
end)

RegisterNetEvent('rsg-voice:server:cycleRange', function()
    local src = source
    local p = players[src]
    if not p then return end
    p.range = p.range % #ranges + 1
    applyMutes(src)
    sync(src)
end)

RegisterNetEvent('rsg-voice:server:radioTalk', function(state)
    local src = source
    local p = players[src]
    if not p or p.radio == 0 then return end
    -- The job may have changed since joining.
    if not canUse(src, p.radio) then return setRadio(src, 0) end
    talking(src, state == true)
end)

RegisterCommand('radio', function(src, args)
    if src == 0 then return end
    local freq = math.tointeger(tonumber(args[1]))
    if not freq then return notify(src, L('usage', '/radio [0-' .. Config.MaxFrequency .. ']')) end
    if not setRadio(src, freq) then return notify(src, L('radio_denied', Config.MaxFrequency)) end
    notify(src, freq == 0 and L('radio_left') or L('radio_joined', freq))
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
    end
    if src == 0 then print(msg) else notify(src, msg) end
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
    for _, channel in ipairs(ranges) do DeleteVoiceChannel(channel) end
    for _, list in ipairs({ radios, calls }) do
        for _, group in pairs(list) do DeleteVoiceChannel(group.channel) end
    end
end)
