# Bot playtest: aggressive

Bot: `tools/playtest_bot.gd -- --profile=aggressive`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | ZONE CLEAR |
| Result time | 52.0 s |
| Kills | 12 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1, boss 1 |
| Downs | 2 / 3 |
| Hits taken | 21 |
| Hits taken by kind | grunt 12, ranged 1, bruiser 1, boss 7 |
| Attacks fired by kind | grunt 14, ranged 1, bruiser 1 |
| Most attackers at once | 2 |
| Damage taken | 258 |
| Swings | 80 |
| Swings that landed | 56 (70%) |
| Hits landed | 56 (one swing can hit two) |
| Missed swings | 24, mean gap 1.79, mean aim -0.13 |
| Blinks | 26 |
| Most enemies at once | 4 |
| First hit taken | 1.5 s |
| First kill | 2.0 s |
| Longest time without a kill | 18.4 s |
| Wave times | wave 1: 14.2 s, wave 2: 9.0 s, wave 3: 28.8 s |
| Essence earned | 485 |
| Essence spent | 120 |
| Essence left | 365 |
| Upgrades bought | BLADES LV 1, IRON SKIN LV 1, BLADES LV 2 |
| Cards picked | Sharpened Edge, Phantom Trail |
| Boss fight time | 17.2 s |
| Boss moves that hit | step, trail, heavy, light |
| Boss rank | S (+150 essence, +250 xp) |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 36.7 s, 48.3 s |

## Review

- Close run: the player went down 2 times.
- Boss rank S: fast kill with a varied moveset.
- Missed swings often pointed away from the enemy: mean aim -0.13 (1.0 is straight at it).
- The first enemy reached the player before the first kill.
- The run ended with 365 essence unspent.

