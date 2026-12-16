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
| Talk on radio | Left Alt (hold) |
| Join a frequency | `/radio 20` (`/radio 0` leaves) |

Settings: `shared/config.lua`. Language: `setr rsg_locale "en"`. See DOCS.md for the API.

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store

`/radio` without a number shows the usage.
