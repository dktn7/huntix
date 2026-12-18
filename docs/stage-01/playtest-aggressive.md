# Bot playtest: aggressive

Bot: `tools/playtest_bot.gd -- --profile=aggressive`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | ZONE CLEAR |
| Result time | 60.2 s |
| Kills | 12 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1, boss 1 |
| Downs | 1 / 3 |
| Hits taken | 16 |
| Hits taken on the move / standing | 16 / 0, 245 / 0 damage |
| Hits taken by kind | grunt 9, ranged 2, bruiser 3, boss 2 |
| Attacks fired by kind | grunt 34, ranged 2, bruiser 4 |
| Most attackers at once | 2 |
| Damage taken | 245 |
| Swings | 47 |
| Swings that landed | 39 (83%) |
| Hits landed | 42 (one swing can hit two) |
| Missed swings | 8, mean gap 1.20, mean aim -0.26 |
| Blinks | 16 |
| Most enemies at once | 4 |
| First hit taken | 1.1 s |
| First kill | 7.9 s |
| Longest time without a kill | 18.0 s |
| Wave times | wave 1: 18.9 s, wave 2: 11.6 s, wave 3: 29.7 s |
| Essence earned | 485 |
| Essence spent | 125 |
| Essence left | 360 |
| Upgrades bought | BLADES LV 1, IRON SKIN LV 1, BLADES LV 2, BLADES LV 3, BLADES LV 4 |
| Cards picked | Phantom Trail, Sharpened Edge, Double Blink |
| Boss fight time | 6.4 s |
| Boss moves that hit | step, light, trail, heavy |
| Boss rank | S (+150 essence, +250 xp) |
| Stepped out of a wind-up | 13.9 s |
| Route walked | 10.8 s on foot between courtyards |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 35.7 s |

## Review

- Boss rank S: fast kill with a varied moveset.
- Missed swings often pointed away from the enemy: mean aim -0.26 (1.0 is straight at it).
- Most damage landed on a moving player (16 hits for 245): the telegraphs are being lost in the crowd.
- The first enemy reached the player before the first kill.
- The run ended with 360 essence unspent.

