# Bot playtest: cautious

Bot: `tools/playtest_bot.gd -- --profile=cautious`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | ZONE CLEAR |
| Result time | 71.4 s |
| Kills | 12 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1, boss 1 |
| Downs | 2 / 3 |
| Hits taken | 28 |
| Hits taken by kind | grunt 10, ranged 1, bruiser 1, boss 16 |
| Attacks fired by kind | grunt 12, ranged 1, bruiser 1 |
| Most attackers at once | 2 |
| Damage taken | 340 |
| Swings | 128 |
| Swings that landed | 111 (87%) |
| Hits landed | 112 (one swing can hit two) |
| Missed swings | 17, mean gap 1.67, mean aim 0.14 |
| Blinks | 8 |
| Most enemies at once | 4 |
| First hit taken | 1.7 s |
| First kill | 3.3 s |
| Longest time without a kill | 35.7 s |
| Wave times | wave 1: 16.0 s, wave 2: 9.8 s, wave 3: 45.6 s |
| Essence earned | 335 |
| Essence spent | 120 |
| Essence left | 215 |
| Upgrades bought | IRON SKIN LV 1, BLADES LV 1, IRON SKIN LV 2 |
| Cards picked | Iron Skin, Soul Siphon |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 44.1 s, 68.1 s |

## Review

- Close run: the player went down 2 times.
- Missed swings often pointed away from the enemy: mean aim 0.14 (1.0 is straight at it).
- The first enemy reached the player before the first kill.
- The run ended with 215 essence unspent.

