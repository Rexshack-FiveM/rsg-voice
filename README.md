# rsg-voice

> **For FiveM for GTA V Enhanced only.** Uses Enhanced's server-side voice API. Not for FiveM Legacy or RedM. Not yet tested on a live server.

Proximity voice with three ranges, radio with job-locked frequencies, calls for phone scripts, routing bucket separation, admin mute and a small HUD with a talking indicator. No `sv_mumble` needed.

## Install
Requires rsg-core and OneSync. Add to server.cfg:

```cfg
voice_internal
ensure rsg-core
ensure rsg-voice
```

Remove `sv_mumble`, pma-voice and any other voice resource. No database tables.

## Controls
| Action | Default |
|---|---|
| Change range | F11 |
| Talk on radio | Caps Lock (hold) |
| Join a frequency | `/radio 20` (`/radio 0` leaves) |

The defaults are `Config.RangeKey` and `Config.RadioKey`. A player who has joined before keeps the key they had; they change it in the game's key settings. Until 1.4.0 the radio was on Left Alt, which is also the rsg-target key.

Settings: `shared/config.lua`. Language: `setr rsg_locale "en"`. See DOCS.md for the API.

## Discord log
Uses the shared webhook system of rsg-core, channel `voice`. Set `set rsg_webhook_voice "https://discord.com/api/webhooks/..."` (or the default `set rsg_webhook`) in server.cfg. Nothing is sent until a webhook is set.
Radio joins and leaves (`Config.LogRadio`), refused radio frequencies, which shows who tries restricted channels (`Config.LogRadioDenied`), and staff `/voicemute` (`Config.LogMute`).

## 1.4.2: fixes

- Losing or switching a job turns a restricted radio frequency off at once. Before, the player kept listening until they pressed the radio key.

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store

`/radio` without a number shows the usage.

## Notifications (1.3.0)
Messages to the player now use rsg-core's notification system (needs rsg-core 2.11.0 or newer): each one has a type (info, success, warning or error) and, where it helps, an icon, and players can review them with `/notifications` or silence the quiet ones with `/dnd`. No settings or behaviour changed.

## rsg-hud (1.4.0)
With rsg-hud 1.2.0 or newer the voice indicator is drawn by the HUD, where players can move and restyle it. Without it the built-in indicator shows as before.
