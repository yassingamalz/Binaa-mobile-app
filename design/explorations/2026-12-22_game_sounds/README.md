# Soft game sounds (BK-132)

Five short, original sounds made by `make_sounds.py` (sums of decaying sine partials with a rounded attack; no samples, no recordings, no network). Files: `apps/binaa_app/assets/audio/sfx/`. Player: `apps/binaa_app/lib/src/common/game_sounds.dart`.

| Sound | When | What it is |
| --- | --- | --- |
| `touch` | The finger lands on something that answers in a game; a sticker is picked up | One small wooden tap, 0.16 s |
| `match` | Right answer; a sticker is put down | Two notes up, 0.65 s |
| `try_again` | Wrong answer | One low open fifth, neither up nor down: neutral, never a buzzer, 0.5 s |
| `game_end` | End of a game | Calm arpeggio, 1.4 s |
| `sticker` | End of a game that opens a sticker (in place of `game_end`) | Small bells, 1.6 s |

Again: `python3 design/explorations/2026-12-22_game_sounds/make_sounds.py` (needs numpy and ffmpeg). It also measures the encoded files and all feedback and instruction voices (114 clips) and writes `measurements.json`.

Measured on 2026-12-22 (dBFS, encoded files; "loudest 50 ms" is the highest RMS of any 50 ms):

| | Peak | Loudest 50 ms |
| --- | --- | --- |
| `touch` | −24.4 | −29.3 |
| `match` | −18.4 | −25.7 |
| `try_again` | −22.4 | −29.1 |
| `game_end` | −18.4 | −25.4 |
| `sticker` | −19.4 | −26.7 |
| Quietest voice clip | −6.8 | −15.9 |
| Voice clips, median | | −9.6 |

- The loudest sound is 9.5 dB below the quietest voice. In the app the child's volume setting (70 % by default) lowers the sounds by about 3 dB more.
- Before a spoken sentence the sound plays first; the voice starts when its notes have sounded (`GameSound.lead`).
- Not verified: listening by a person, and on a phone speaker. Whether the sounds suit the children is for the specialist [Assumption – pending D6].
