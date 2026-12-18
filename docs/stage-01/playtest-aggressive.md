# Bot playtest: aggressive

Bot: `tools/playtest_bot.gd -- --profile=aggressive`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | ZONE CLEAR |
| Result time | 62.2 s |
| Kills | 12 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1, boss 1 |
| Downs | 1 / 3 |
| Hits taken | 13 |
| Hits taken on the move / standing | 7 / 6, 84 / 137 damage |
| Hits taken by kind | grunt 6, bruiser 2, boss 5 |
| Attacks fired by kind | grunt 30, bruiser 4 |
| Most attackers at once | 2 |
| Damage taken | 221 |
| Swings | 54 |
| Swings that landed | 37 (69%) |
| Hits landed | 38 (one swing can hit two) |
| Missed swings | 17, mean gap 1.23, mean aim -0.81 |
| Blinks | 20 |
| Most enemies at once | 4 |
| First hit taken | 1.1 s |
| First kill | 5.0 s |
| Longest time without a kill | 24.3 s |
| Wave times | wave 1: 17.6 s, wave 2: 11.8 s, wave 3: 32.9 s |
| Essence earned | 485 |
| Essence spent | 125 |
| Essence left | 360 |
| Upgrades bought | BLADES LV 1, IRON SKIN LV 1, BLADES LV 2, BLADES LV 3, BLADES LV 4 |
| Cards picked | Sharpened Edge, Phantom Trail, Sharpened Edge |
| Boss fight time | 13.6 s |
| Boss moves that hit | step, trail, heavy, light |
| Boss rank | S (+150 essence, +250 xp) |
| Stepped out of a wind-up | 12.8 s |
| Route walked | 11.3 s on foot between courtyards |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 50.2 s |

## Review

- Boss rank S: fast kill with a varied moveset.
- Missed swings often pointed away from the enemy: mean aim -0.81 (1.0 is straight at it).
- Most damage landed on a moving player (7 hits for 84): the telegraphs are being lost in the crowd.
- The first enemy reached the player before the first kill.
- The run ended with 360 essence unspent.

