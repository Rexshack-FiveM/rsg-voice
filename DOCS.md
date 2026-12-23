# rsg-voice documentation

> **For FiveM for GTA V Enhanced only.**

## How it works
The server creates every channel, so clients cannot join or listen on their own.
- Proximity: one spatial channel per range in each routing bucket, so instances are separated (checked every `Config.BucketCheck` ms; radio and calls still cross buckets). Players are in all of their bucket's channels and can speak only in their chosen one.
- Radio and calls: non-spatial channels, created on demand and deleted when empty.
- Voice starts when a character loads and stops on logout.

## Configuration
`shared/config.lua`: ranges, default range, keys, maximum frequency and restricted frequencies.

## Server exports
| Export | Purpose |
|---|---|
| `SetRadio(src, freq)` | Join a frequency, 0 leaves. Job limits apply. |
| `SetCall(src, id)` | Join a call, 0 leaves. Give both callers the same id. The caller checks who may join. |
| `SetMuted(src, bool)` | Mute or unmute a player. |

## Commands
`/radio [freq]`, `/voicemute [id]` (ace restricted).

## Database
None.

## Languages
en, de, el, es, fr, ja, nl, pl, pt-br, ro

## Indicators and sounds
- The range box lights up while your own voice is picked up.
- Radio transmissions start and end with a click for the talker and listeners (`Config.RadioClicks`).

## Known limitations
- Not tested on a live Enhanced server. The talking indicator and clicks in particular need checking in game.
- No radio or phone audio filter, and no per-player volume: Enhanced's voice API does not offer either.
- The indicator shows only your own voice; nearby speakers are not listed.

`/radio` without a number shows the usage.

## Discord log
Uses the shared webhook system of rsg-core, channel `voice`. Set `set rsg_webhook_voice "https://discord.com/api/webhooks/..."` (or the default `set rsg_webhook`) in server.cfg. Nothing is sent until a webhook is set.
Radio joins and leaves (`Config.LogRadio`), refused radio frequencies, which shows who tries restricted channels (`Config.LogRadioDenied`), and staff `/voicemute` (`Config.LogMute`).
Entries are embeds with the player, character, job, Discord mention, license and position. Use `/webhooktest voice` to check it. See the rsg-core DOCS.md for every option.

## Changes in 1.2.1
- Radio talk presses (10 per second) and range changes (4 per second) are rate limited per player; the radio access check uses the cheap `GetJob` export.

## Notifications (1.3.0)
Messages to the player now use rsg-core's notification system (needs rsg-core 2.11.0 or newer): each one has a type (info, success, warning or error) and, where it helps, an icon, and players can review them with `/notifications` or silence the quiet ones with `/dnd`. No settings or behaviour changed.

## Other HUDs (1.4.0)
- Client event `rsg-voice:client:hud (data or false)`: fired whenever the indicator changes. `data` has `muted`, `speaking`, `transmitting`, `step`, `steps`, `range`, `radio`, `call`, `mutedText` and `talkers`.
- Client export `GetHudState()`: the same data, or false.
- Client export `SetIndicatorHidden(true or false)`: hides the built-in indicator while another HUD draws it. rsg-hud does this itself.

## 1.4.2: fixes

- Losing or switching a job turns a restricted radio frequency off at once. Before, the player kept listening until they pressed the radio key.
