# Bot playtest: aggressive

Bot: `tools/playtest_bot.gd -- --profile=aggressive`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | STAGE CLEAR |
| Result time | 51.3 s |
| Kills | 9 / 9 |
| Downs | 2 / 3 |
| Hits taken | 44 |
| Damage taken | 260 |
| Swings | 87 |
| Swings that landed | 46 (53%) |
| Hits landed | 53 (one swing can hit two) |
| Missed swings | 41, mean gap 1.53, mean aim 0.14 |
| Blinks | 10 |
| Most enemies at once | 4 |
| First hit taken | 0.8 s |
| First kill | 5.8 s |
| Longest time without a kill | 15.7 s |
| Wave times | wave 2: 29.5 s, wave 3: 12.1 s |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 16.2 s, 39.5 s |

## Review

- Close run: the player went down 2 times.
- Missed swings often pointed away from the enemy: mean aim 0.14 (1.0 is straight at it).
- The first enemy reached the player before the first kill.

