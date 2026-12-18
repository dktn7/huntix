# Bot playtest: cautious

Bot: `tools/playtest_bot.gd -- --profile=cautious`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | STAGE FAILED |
| Result time | 92.2 s |
| Kills | 11 / 12 |
| Kills by kind | grunt 9, ranged 1, bruiser 1 |
| Downs | 3 / 3 |
| Hits taken | 33 |
| Hits taken by kind | grunt 16, ranged 2, bruiser 4, boss 11 |
| Attacks fired by kind | grunt 20, ranged 2, bruiser 4 |
| Most attackers at once | 2 |
| Damage taken | 629 |
| Swings | 113 |
| Swings that landed | 44 (39%) |
| Hits landed | 49 (one swing can hit two) |
| Missed swings | 69, mean gap 1.57, mean aim -0.99 |
| Blinks | 24 |
| Most enemies at once | 4 |
| First hit taken | 1.3 s |
| First kill | 5.5 s |
| Longest time without a kill | 40.9 s |
| Wave times | wave 1: 23.1 s, wave 2: 18.2 s, wave 3: 50.9 s |
| Essence earned | 135 |
| Essence spent | 125 |
| Essence left | 10 |
| Upgrades bought | IRON SKIN LV 1, BLADES LV 1, IRON SKIN LV 2, IRON SKIN LV 3, IRON SKIN LV 4 |
| Cards picked | Mana Shard, Soul Siphon, Iron Skin |
| Route walked | 11.0 s on foot between courtyards |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 29.4 s, 69.0 s |

## Review

- Missed swings often pointed away from the enemy: mean aim -0.99 (1.0 is straight at it).
- The first enemy reached the player before the first kill.
- The stage ended on the down limit (3 of 3).

