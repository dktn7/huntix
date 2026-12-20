# Bot playtest: cautious

Bot: `tools/playtest_bot.gd -- --profile=cautious`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | ZONE CLEAR |
| Result time | 111.4 s |
| Kills | 12 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1, boss 1 |
| Downs | 2 / 3 |
| Hits taken | 31 |
| Hits taken on the move / standing | 18 / 13, 224 / 344 damage |
| Hits taken by kind | grunt 10, ranged 1, bruiser 5, boss 15 |
| Attacks fired by kind | grunt 40, ranged 4, bruiser 6 |
| Most attackers at once | 2 |
| Damage taken | 568 |
| Swings | 126 |
| Swings that landed | 58 (46%) |
| Hits landed | 66 (one swing can hit two) |
| Missed swings | 68, mean gap 1.59, mean aim -0.94 |
| Blinks | 14 |
| Most enemies at once | 4 |
| First hit taken | 5.1 s |
| First kill | 4.6 s |
| Longest time without a kill | 54.5 s |
| Wave times | wave 1: 20.1 s, wave 2: 21.3 s, wave 3: 70.0 s |
| Essence earned | 385 |
| Essence spent | 125 |
| Essence left | 260 |
| Upgrades bought | IRON SKIN LV 1, BLADES LV 1, IRON SKIN LV 2, IRON SKIN LV 3, IRON SKIN LV 4 |
| Cards picked | Soul Siphon, Veiled Shade, Sharpened Edge |
| Boss fight time | 43.7 s |
| Boss moves that hit | step, light |
| Boss rank | B (+50 essence, +75 xp) |
| Stepped out of a wind-up | 16.3 s |
| Route walked | 13.1 s on foot between courtyards |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 78.9 s, 100.8 s |

## Review

- Close run: the player went down 2 times.
- Missed swings often pointed away from the enemy: mean aim -0.94 (1.0 is straight at it).
- Most damage landed on a moving player (18 hits for 224): the telegraphs are being lost in the crowd.
- The run ended with 260 essence unspent.

