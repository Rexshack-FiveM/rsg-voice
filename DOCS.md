# rsg-voice documentation

> **For FiveM for GTA V Enhanced only.**

## How it works
The server creates every channel, so clients cannot join or listen on their own.
- Proximity: one spatial channel per range. Players are in all of them and can speak only in their chosen one.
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

## Known limitations
- Not tested on a live Enhanced server.
- No talking indicator for proximity voice.
- No radio or phone audio effect, and no per-player volume.
- Routing buckets are not separated: logged-in players in different buckets at the same spot may hear each other.

`/radio` without a number shows the usage.
