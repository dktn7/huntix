# Bot playtest: cautious

Bot: `tools/playtest_bot.gd -- --profile=cautious`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | STAGE CLEAR |
| Result time | 58.5 s |
| Kills | 9 / 9 |
| Downs | 2 / 3 |
| Hits taken | 37 |
| Damage taken | 218 |
| Swings | 71 |
| Swings that landed | 42 (59%) |
| Hits landed | 63 (one swing can hit two) |
| Missed swings | 29, mean gap 1.66, mean aim -0.39 |
| Blinks | 40 |
| Most enemies at once | 4 |
| First hit taken | 1.0 s |
| First kill | 3.1 s |
| Longest time without a kill | 26.2 s |
| Wave times | wave 2: 25.4 s, wave 3: 25.4 s |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 28.3 s, 52.7 s |

## Review

- Close run: the player went down 2 times.
- Missed swings often pointed away from the enemy: mean aim -0.39 (1.0 is straight at it).
- The first enemy reached the player before the first kill.

