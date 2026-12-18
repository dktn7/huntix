# Bot playtest: aggressive

Bot: `tools/playtest_bot.gd -- --profile=aggressive`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | STAGE FAILED |
| Result time | 59.9 s |
| Kills | 11 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1 |
| Downs | 3 / 3 |
| Hits taken | 26 |
| Hits taken by kind | grunt 19, bruiser 2, boss 5 |
| Attacks fired by kind | grunt 21, ranged 1, bruiser 4 |
| Most attackers at once | 2 |
| Damage taken | 374 |
| Swings | 72 |
| Swings that landed | 47 (65%) |
| Hits landed | 49 (one swing can hit two) |
| Missed swings | 25, mean gap 1.16, mean aim -0.20 |
| Blinks | 20 |
| Most enemies at once | 4 |
| First hit taken | 1.5 s |
| First kill | 2.0 s |
| Longest time without a kill | 20.4 s |
| Wave times | wave 1: 18.7 s, wave 2: 9.7 s, wave 3: 31.5 s |
| Essence earned | 135 |
| Essence spent | 125 |
| Essence left | 10 |
| Upgrades bought | BLADES LV 1, IRON SKIN LV 1, BLADES LV 2, BLADES LV 3, BLADES LV 4 |
| Cards picked | Sharpened Edge, Soul Siphon, Sharpened Edge |
| Route walked | 10.3 s on foot between courtyards |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 11.1 s, 35.0 s |

## Review

- Missed swings often pointed away from the enemy: mean aim -0.20 (1.0 is straight at it).
- The first enemy reached the player before the first kill.
- The stage ended on the down limit (3 of 3).

