# Bot playtest: masher

Bot: `tools/playtest_bot.gd -- --profile=masher`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | STAGE FAILED |
| Result time | 73.7 s |
| Kills | 0 / 12 |
| Kills by kind | none |
| Downs | 3 / 3 |
| Hits taken | 45 |
| Hits taken by kind | grunt 45 |
| Attacks fired by kind | grunt 82 |
| Most attackers at once | 2 |
| Damage taken | 300 |
| Swings | 106 |
| Swings that landed | 1 (1%) |
| Hits landed | 2 (one swing can hit two) |
| Missed swings | 105, mean gap 1.96, mean aim -0.60 |
| Blinks | 45 |
| Most enemies at once | 4 |
| First hit taken | 1.6 s |
| First kill | none |
| Longest time without a kill | 0.0 s |
| Wave times | wave 1: 73.7 s |
| Essence earned | 0 |
| Essence spent | 0 |
| Essence left | 0 |
| Upgrades bought | none |
| Cards picked | none |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 23.8 s, 45.6 s |

## Review

- Many swings miss: only 1 of 106 landed.
- Missed swings often pointed away from the enemy: mean aim -0.60 (1.0 is straight at it).
- The stage ended on the down limit (3 of 3).

