Config = {}
-- Proximity ranges in metres, shortest first. key is a locale key.
Config.Ranges = {
    { key = 'whisper', distance = 3.0 },
    { key = 'normal', distance = 8.0 },
    { key = 'shout', distance = 18.0 },
}
Config.DefaultRange = 2
Config.RangeKey = 'F11'
Config.RadioKey = 'CAPITAL' -- caps lock (left alt is the target key of rsg-target)
Config.MaxFrequency = 999
-- Frequencies only these jobs may join.
Config.RestrictedRadio = {
    { from = 1, to = 5, jobs = { police = true } },
    { from = 6, to = 10, jobs = { ambulance = true, police = true } },
}
Config.RadioClicks = true -- click when a radio transmission starts and ends
Config.BucketCheck = 1000 -- ms between routing bucket checks

-- Discord log (rsg-core webhook channel "voice").
Config.LogRadio = true -- players joining or leaving a radio frequency
Config.LogRadioDenied = true -- players trying a frequency they may not use (shows who tries to reach restricted channels)
Config.LogMute = true -- /voicemute by staff
