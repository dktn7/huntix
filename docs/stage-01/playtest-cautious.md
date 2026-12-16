# Bot playtest: cautious

Bot: `tools/playtest_bot.gd -- --profile=cautious`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | STAGE CLEAR |
| Result time | 31.4 s |
| Kills | 11 / 11 |
| Kills by kind | grunt 9, ranged 1, bruiser 1 |
| Downs | 0 / 3 |
| Hits taken | 10 |
| Hits taken by kind | grunt 8, ranged 1, bruiser 1 |
| Attacks fired by kind | grunt 10, ranged 1, bruiser 1 |
| Most attackers at once | 2 |
| Damage taken | 78 |
| Swings | 78 |
| Swings that landed | 74 (95%) |
| Hits landed | 74 (one swing can hit two) |
| Missed swings | 4, mean gap 1.67, mean aim -0.45 |
| Blinks | 0 |
| Most enemies at once | 4 |
| First hit taken | 3.1 s |
| First kill | 3.0 s |
| Longest time without a kill | 4.5 s |
| Wave times | wave 1: 11.9 s, wave 2: 9.8 s, wave 3: 9.8 s |
| Essence earned | 110 |
| Essence spent | 60 |
| Essence left | 50 |
| Upgrades bought | IRON SKIN LV 1, BLADES LV 1 |
| Pause test | paused 0.3 s at 4.0 s, moved 0.11 units while paused |

## Review

- Missed swings often pointed away from the enemy: mean aim -0.45 (1.0 is straight at it).
- The player moved during the pause: 0.11 units.
- The run ended with 50 essence unspent.

