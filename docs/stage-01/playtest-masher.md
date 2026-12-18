# Bot playtest: masher

Bot: `tools/playtest_bot.gd -- --profile=masher`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | STAGE FAILED |
| Result time | 41.2 s |
| Kills | 0 / 12 |
| Kills by kind | none |
| Downs | 3 / 3 |
| Hits taken | 27 |
| Hits taken on the move / standing | 27 / 0, 300 / 0 damage |
| Hits taken by kind | grunt 27 |
| Attacks fired by kind | grunt 50 |
| Most attackers at once | 2 |
| Damage taken | 300 |
| Swings | 54 |
| Swings that landed | 2 (4%) |
| Hits landed | 3 (one swing can hit two) |
| Missed swings | 52, mean gap 2.74, mean aim -0.52 |
| Blinks | 25 |
| Most enemies at once | 4 |
| First hit taken | 1.7 s |
| First kill | none |
| Longest time without a kill | 0.0 s |
| Wave times | wave 1: 41.2 s |
| Essence earned | 0 |
| Essence spent | 0 |
| Essence left | 0 |
| Upgrades bought | none |
| Cards picked | none |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 14.7 s, 27.3 s |

## Review

- Many swings miss: only 2 of 54 landed.
- Missed swings were out of reach: mean gap 2.74 at a miss (light reach ends at 2.7).
- Missed swings often pointed away from the enemy: mean aim -0.52 (1.0 is straight at it).
- Most damage landed on a moving player (27 hits for 300): the telegraphs are being lost in the crowd.
- The stage ended on the down limit (3 of 3).

