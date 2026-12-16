# Bot playtest: aggressive

Bot: `tools/playtest_bot.gd -- --profile=aggressive`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | ZONE CLEAR |
| Result time | 57.9 s |
| Kills | 12 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1, boss 1 |
| Downs | 2 / 3 |
| Hits taken | 24 |
| Hits taken by kind | grunt 13, ranged 1, bruiser 1, boss 9 |
| Attacks fired by kind | grunt 15, ranged 1, bruiser 1 |
| Most attackers at once | 2 |
| Damage taken | 318 |
| Swings | 91 |
| Swings that landed | 74 (81%) |
| Hits landed | 77 (one swing can hit two) |
| Missed swings | 17, mean gap 1.49, mean aim 0.62 |
| Blinks | 121 |
| Most enemies at once | 4 |
| First hit taken | 1.6 s |
| First kill | 3.8 s |
| Longest time without a kill | 22.4 s |
| Wave times | wave 1: 14.9 s, wave 2: 10.2 s, wave 3: 32.9 s |
| Essence earned | 335 |
| Essence spent | 120 |
| Essence left | 215 |
| Upgrades bought | BLADES LV 1, IRON SKIN LV 1, BLADES LV 2 |
| Cards picked | Sharpened Edge, Phantom Trail |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 38.7 s, 51.1 s |

## Review

- Close run: the player went down 2 times.
- Missed swings often pointed away from the enemy: mean aim 0.62 (1.0 is straight at it).
- The first enemy reached the player before the first kill.
- The run ended with 215 essence unspent.

