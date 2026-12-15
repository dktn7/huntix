# Bot playtest: masher

Bot: `tools/playtest_bot.gd -- --profile=masher`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | STAGE FAILED |
| Result time | 73.5 s |
| Kills | 0 / 9 |
| Downs | 3 / 3 |
| Hits taken | 51 |
| Damage taken | 300 |
| Swings | 97 |
| Swings that landed | 1 (1%) |
| Hits landed | 1 (one swing can hit two) |
| Missed swings | 96, mean gap 1.75, mean aim -0.34 |
| Blinks | 45 |
| Most enemies at once | 2 |
| First hit taken | 1.3 s |
| First kill | none |
| Longest time without a kill | 0.0 s |
| Wave times | none |
| Essence earned | 0 |
| Essence spent | 0 |
| Essence left | 0 |
| Upgrades bought | none |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 24.9 s, 49.0 s |

## Review

- Many swings miss: only 1 of 97 landed.
- Missed swings often pointed away from the enemy: mean aim -0.34 (1.0 is straight at it).
- The stage ended on the down limit (3 of 3).

