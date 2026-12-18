# Bot playtest: cautious

Bot: `tools/playtest_bot.gd -- --profile=cautious`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | ZONE CLEAR |
| Result time | 135.9 s |
| Kills | 12 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1, boss 1 |
| Downs | 2 / 3 |
| Hits taken | 38 |
| Hits taken on the move / standing | 18 / 20, 240 / 312 damage |
| Hits taken by kind | grunt 11, ranged 2, bruiser 1, boss 24 |
| Attacks fired by kind | grunt 33, ranged 3, bruiser 9 |
| Most attackers at once | 2 |
| Damage taken | 552 |
| Swings | 110 |
| Swings that landed | 44 (40%) |
| Hits landed | 48 (one swing can hit two) |
| Missed swings | 66, mean gap 1.56, mean aim -0.92 |
| Blinks | 153 |
| Most enemies at once | 4 |
| First hit taken | 2.2 s |
| First kill | 9.9 s |
| Longest time without a kill | 59.1 s |
| Wave times | wave 1: 19.3 s, wave 2: 17.5 s, wave 3: 99.2 s |
| Essence earned | 385 |
| Essence spent | 125 |
| Essence left | 260 |
| Upgrades bought | IRON SKIN LV 1, BLADES LV 1, IRON SKIN LV 2, IRON SKIN LV 3, IRON SKIN LV 4 |
| Cards picked | Iron Skin, Swift Soles, Soul Siphon |
| Boss fight time | 47.6 s |
| Boss moves that hit | step, light |
| Boss rank | B (+50 essence, +75 xp) |
| Stepped out of a wind-up | 14.0 s |
| Route walked | 11.0 s on foot between courtyards |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 107.0 s, 129.4 s |

## Review

- Close run: the player went down 2 times.
- Missed swings often pointed away from the enemy: mean aim -0.92 (1.0 is straight at it).
- The first enemy reached the player before the first kill.
- The run ended with 260 essence unspent.

