# Bot playtest: aggressive

Bot: `tools/playtest_bot.gd -- --profile=aggressive`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | ZONE CLEAR |
| Result time | 53.0 s |
| Kills | 12 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1, boss 1 |
| Downs | 2 / 3 |
| Hits taken | 22 |
| Hits taken by kind | grunt 13, ranged 1, bruiser 1, boss 7 |
| Attacks fired by kind | grunt 14, ranged 1, bruiser 1 |
| Most attackers at once | 2 |
| Damage taken | 258 |
| Swings | 83 |
| Swings that landed | 57 (69%) |
| Hits landed | 57 (one swing can hit two) |
| Missed swings | 26, mean gap 1.70, mean aim 0.06 |
| Blinks | 24 |
| Most enemies at once | 4 |
| First hit taken | 1.5 s |
| First kill | 2.0 s |
| Longest time without a kill | 19.9 s |
| Wave times | wave 1: 13.4 s, wave 2: 10.2 s, wave 3: 29.4 s |
| Essence earned | 485 |
| Essence spent | 120 |
| Essence left | 365 |
| Upgrades bought | BLADES LV 1, IRON SKIN LV 1, BLADES LV 2 |
| Cards picked | Sharpened Edge, Phantom Trail |
| Boss fight time | 18.7 s |
| Boss moves that hit | light, step, trail, heavy |
| Boss rank | S (+150 essence, +250 xp) |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 36.2 s, 48.0 s |

## Review

- Close run: the player went down 2 times.
- Boss rank S: fast kill with a varied moveset.
- Missed swings often pointed away from the enemy: mean aim 0.06 (1.0 is straight at it).
- The first enemy reached the player before the first kill.
- The run ended with 365 essence unspent.

