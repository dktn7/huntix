# Bot playtest: cautious

Bot: `tools/playtest_bot.gd -- --profile=cautious`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | ZONE CLEAR |
| Result time | 110.3 s |
| Kills | 12 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1, boss 1 |
| Downs | 2 / 3 |
| Hits taken | 43 |
| Hits taken on the move / standing | 33 / 10, 493 / 80 damage |
| Hits taken by kind | grunt 20, ranged 1, bruiser 4, boss 18 |
| Attacks fired by kind | grunt 47, ranged 3, bruiser 5 |
| Most attackers at once | 2 |
| Damage taken | 573 |
| Swings | 119 |
| Swings that landed | 58 (49%) |
| Hits landed | 63 (one swing can hit two) |
| Missed swings | 61, mean gap 1.58, mean aim -0.90 |
| Blinks | 29 |
| Most enemies at once | 4 |
| First hit taken | 2.2 s |
| First kill | 9.9 s |
| Longest time without a kill | 51.2 s |
| Wave times | wave 1: 19.2 s, wave 2: 25.7 s, wave 3: 65.3 s |
| Essence earned | 435 |
| Essence spent | 125 |
| Essence left | 310 |
| Upgrades bought | IRON SKIN LV 1, BLADES LV 1, IRON SKIN LV 2, IRON SKIN LV 3, IRON SKIN LV 4 |
| Cards picked | Iron Skin, Iron Skin, Soul Siphon |
| Boss fight time | 40.8 s |
| Boss moves that hit | step, light |
| Boss rank | A (+100 essence, +150 xp) |
| Stepped out of a wind-up | 17.9 s |
| Route walked | 9.0 s on foot between courtyards |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 34.5 s, 88.6 s |

## Review

- Close run: the player went down 2 times.
- Missed swings often pointed away from the enemy: mean aim -0.90 (1.0 is straight at it).
- Most damage landed on a moving player (33 hits for 493): the telegraphs are being lost in the crowd.
- The first enemy reached the player before the first kill.
- The run ended with 310 essence unspent.

