# Bot playtest: cautious

Bot: `tools/playtest_bot.gd -- --profile=cautious`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | ZONE CLEAR |
| Result time | 64.2 s |
| Kills | 12 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1, boss 1 |
| Downs | 1 / 3 |
| Hits taken | 30 |
| Hits taken by kind | grunt 11, ranged 1, bruiser 1, boss 17 |
| Attacks fired by kind | grunt 14, ranged 1, bruiser 1 |
| Most attackers at once | 2 |
| Damage taken | 360 |
| Swings | 130 |
| Swings that landed | 76 (58%) |
| Hits landed | 76 (one swing can hit two) |
| Missed swings | 54, mean gap 3.35, mean aim -0.84 |
| Blinks | 6 |
| Most enemies at once | 4 |
| First hit taken | 1.3 s |
| First kill | 3.1 s |
| Longest time without a kill | 32.0 s |
| Wave times | wave 1: 12.9 s, wave 2: 10.6 s, wave 3: 40.6 s |
| Essence earned | 435 |
| Essence spent | 125 |
| Essence left | 310 |
| Upgrades bought | IRON SKIN LV 1, BLADES LV 1, IRON SKIN LV 2, IRON SKIN LV 3, IRON SKIN LV 4 |
| Cards picked | Iron Skin, Sharpened Edge, Swift Soles |
| Boss fight time | 30.6 s |
| Boss moves that hit | step, light |
| Boss rank | A (+100 essence, +150 xp) |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 47.0 s |

## Review

- Missed swings were out of reach: mean gap 3.35 at a miss (light reach ends at 2.7).
- Missed swings often pointed away from the enemy: mean aim -0.84 (1.0 is straight at it).
- The first enemy reached the player before the first kill.
- The run ended with 310 essence unspent.

