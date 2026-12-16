# Bot playtest: aggressive

Bot: `tools/playtest_bot.gd -- --profile=aggressive`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | STAGE CLEAR |
| Result time | 38.0 s |
| Kills | 11 / 11 |
| Kills by kind | grunt 9, ranged 1, bruiser 1 |
| Downs | 1 / 3 |
| Hits taken | 16 |
| Hits taken by kind | grunt 13, ranged 1, bruiser 2 |
| Attacks fired by kind | grunt 15, ranged 1, bruiser 2 |
| Most attackers at once | 2 |
| Damage taken | 125 |
| Swings | 63 |
| Swings that landed | 53 (84%) |
| Hits landed | 56 (one swing can hit two) |
| Missed swings | 10, mean gap 1.28, mean aim 0.66 |
| Blinks | 14 |
| Most enemies at once | 4 |
| First hit taken | 1.6 s |
| First kill | 3.8 s |
| Longest time without a kill | 7.7 s |
| Wave times | wave 1: 14.7 s, wave 2: 10.2 s, wave 3: 13.0 s |
| Essence earned | 110 |
| Essence spent | 60 |
| Essence left | 50 |
| Upgrades bought | BLADES LV 1, IRON SKIN LV 1 |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 35.3 s |

## Review

- Missed swings often pointed away from the enemy: mean aim 0.66 (1.0 is straight at it).
- The first enemy reached the player before the first kill.
- The run ended with 50 essence unspent.

