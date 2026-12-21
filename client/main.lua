local state, talkers, transmitting, speaking = nil, {}, false, false

local function click(name)
    if Config.RadioClicks then PlaySoundFrontend(-1, name, 'CB_RADIO_SFX', true) end
end

-- Another HUD can draw the indicator instead: it listens to rsg-voice:client:hud and hides ours.
local indicatorHidden, hudState = false, false

local function render()
    if not state then
        hudState = false
        TriggerEvent('rsg-voice:client:hud', false)
        return SendNUIMessage({ visible = false })
    end
    local names = {}
    for _, name in pairs(talkers) do names[#names + 1] = name end
    hudState = {
        visible = true, muted = state.muted, transmitting = transmitting, speaking = speaking,
        step = state.range, steps = #Config.Ranges,
        range = L(Config.Ranges[state.range].key),
        radio = state.radio ~= 0 and L('radio', state.radio) or false,
        call = state.call ~= 0 and L('on_call') or false,
        mutedText = L('muted'), talkers = names,
    }
    TriggerEvent('rsg-voice:client:hud', hudState)
    SendNUIMessage(indicatorHidden and { visible = false } or hudState)
end

exports('GetHudState', function() return hudState end)
exports('SetIndicatorHidden', function(hidden)
    hidden = hidden == true
    if hidden == indicatorHidden then return end
    indicatorHidden = hidden
    render()
end)

RegisterNetEvent('rsg-voice:client:state', function(data)
    if not data or not state or data.radio ~= state.radio then talkers = {} end
    state = data or nil
    if not state or state.radio == 0 then transmitting = false end
    render()
end)

RegisterNetEvent('rsg-voice:client:radioTalker', function(id, name)
    if name and not talkers[id] then click('Start_Squelch') elseif not name and talkers[id] then click('End_Squelch') end
    talkers[id] = name or nil
    render()
end)

RegisterCommand('voicerange', function()
    if state then TriggerServerEvent('rsg-voice:server:cycleRange') end
end, false)
RegisterKeyMapping('voicerange', L('key_range'), 'keyboard', Config.RangeKey)

RegisterCommand('+radiotalk', function()
    if transmitting or not state or state.radio == 0 or state.muted or IsEntityDead(PlayerPedId()) then return end
    transmitting = true
    click('Start_Squelch')
    TriggerServerEvent('rsg-voice:server:radioTalk', true)
    render()
    CreateThread(function()
        while transmitting do
            -- Hold the game's push-to-talk so the mic opens with the radio key.
            SetControlNormal(0, 249, 1.0)
            SetControlNormal(1, 249, 1.0)
            SetControlNormal(2, 249, 1.0)
            Wait(0)
        end
    end)
end, false)

RegisterCommand('-radiotalk', function()
    if not transmitting then return end
    transmitting = false
    click('End_Squelch')
    TriggerServerEvent('rsg-voice:server:radioTalk', false)
    render()
end, false)
RegisterKeyMapping('+radiotalk', L('key_radio'), 'keyboard', Config.RadioKey)

-- Lights the HUD while your own voice is being picked up.
CreateThread(function()
    while true do
        Wait(150)
        local now = state ~= nil and not state.muted and NetworkIsPlayerTalking(PlayerId()) and true or false
        if now ~= speaking then
            speaking = now
            render()
        end
    end
end)

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(100) end
    Wait(1000) -- let the NUI page load
    TriggerServerEvent('rsg-voice:server:ready')
end)
