# Bot playtest: cautious

Bot: `tools/playtest_bot.gd -- --profile=cautious`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | ZONE CLEAR |
| Result time | 88.4 s |
| Kills | 12 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1, boss 1 |
| Downs | 2 / 3 |
| Hits taken | 39 |
| Hits taken by kind | grunt 12, ranged 1, bruiser 1, boss 25 |
| Attacks fired by kind | grunt 16, ranged 1, bruiser 1 |
| Most attackers at once | 2 |
| Damage taken | 524 |
| Swings | 162 |
| Swings that landed | 70 (43%) |
| Hits landed | 70 (one swing can hit two) |
| Missed swings | 92, mean gap 1.57, mean aim -0.92 |
| Blinks | 20 |
| Most enemies at once | 4 |
| First hit taken | 1.3 s |
| First kill | 3.1 s |
| Longest time without a kill | 51.4 s |
| Wave times | wave 1: 14.2 s, wave 2: 13.0 s, wave 3: 61.1 s |
| Essence earned | 385 |
| Essence spent | 120 |
| Essence left | 265 |
| Upgrades bought | IRON SKIN LV 1, BLADES LV 1, IRON SKIN LV 2 |
| Cards picked | Iron Skin, Soul Siphon |
| Boss fight time | 50.2 s |
| Boss moves that hit | light, step |
| Boss rank | B (+50 essence, +75 xp) |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 54.8 s, 73.5 s |

## Review

- Close run: the player went down 2 times.
- Missed swings often pointed away from the enemy: mean aim -0.92 (1.0 is straight at it).
- The first enemy reached the player before the first kill.
- The run ended with 265 essence unspent.

