# Bot playtest: cautious

Bot: `tools/playtest_bot.gd -- --profile=cautious`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | ZONE CLEAR |
| Result time | 77.0 s |
| Kills | 12 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1, boss 1 |
| Downs | 2 / 3 |
| Hits taken | 28 |
| Hits taken by kind | grunt 9, ranged 1, bruiser 1, boss 17 |
| Attacks fired by kind | grunt 11, ranged 1, bruiser 1 |
| Most attackers at once | 2 |
| Damage taken | 380 |
| Swings | 118 |
| Swings that landed | 112 (95%) |
| Hits landed | 112 (one swing can hit two) |
| Missed swings | 6, mean gap 1.34, mean aim -0.69 |
| Blinks | 40 |
| Most enemies at once | 4 |
| First hit taken | 3.1 s |
| First kill | 3.0 s |
| Longest time without a kill | 46.0 s |
| Wave times | wave 1: 12.0 s, wave 2: 9.8 s, wave 3: 55.1 s |
| Essence earned | 335 |
| Essence spent | 120 |
| Essence left | 215 |
| Upgrades bought | IRON SKIN LV 1, BLADES LV 1, IRON SKIN LV 2 |
| Cards picked | Iron Skin, Soul Siphon |
| Pause test | paused 0.3 s at 4.0 s, moved 0.11 units while paused |
| Downs at | 50.0 s, 67.9 s |

## Review

- Close run: the player went down 2 times.
- Missed swings often pointed away from the enemy: mean aim -0.69 (1.0 is straight at it).
- The player moved during the pause: 0.11 units.
- The run ended with 215 essence unspent.

