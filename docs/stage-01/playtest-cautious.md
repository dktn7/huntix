# Bot playtest: cautious

Bot: `tools/playtest_bot.gd -- --profile=cautious`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | STAGE CLEAR |
| Result time | 31.0 s |
| Kills | 11 / 11 |
| Kills by kind | grunt 9, ranged 1, bruiser 1 |
| Downs | 0 / 3 |
| Hits taken | 11 |
| Hits taken by kind | grunt 9, ranged 1, bruiser 1 |
| Attacks fired by kind | grunt 11, ranged 1, bruiser 1 |
| Most attackers at once | 2 |
| Damage taken | 85 |
| Swings | 77 |
| Swings that landed | 74 (96%) |
| Hits landed | 74 (one swing can hit two) |
| Missed swings | 3, mean gap 1.93, mean aim -0.42 |
| Blinks | 0 |
| Most enemies at once | 4 |
| First hit taken | 3.1 s |
| First kill | 3.0 s |
| Longest time without a kill | 4.5 s |
| Wave times | wave 1: 12.0 s, wave 2: 9.8 s, wave 3: 9.1 s |
| Essence earned | 135 |
| Essence spent | 120 |
| Essence left | 15 |
| Upgrades bought | IRON SKIN LV 1, BLADES LV 1, IRON SKIN LV 2 |
| Cards picked | Iron Skin, Soul Siphon |
| Pause test | paused 0.3 s at 4.0 s, moved 0.11 units while paused |

## Review

- Missed swings often pointed away from the enemy: mean aim -0.42 (1.0 is straight at it).
- The player moved during the pause: 0.11 units.

