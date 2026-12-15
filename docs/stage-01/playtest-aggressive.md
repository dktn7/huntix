# Bot playtest: aggressive

Bot: `tools/playtest_bot.gd -- --profile=aggressive`, headless, 60 fps.
Run on the real scene with keyboard input events, the same path a person uses.

| Measure | Value |
|---|---|
| Result | STAGE CLEAR |
| Result time | 48.2 s |
| Kills | 9 / 9 |
| Downs | 2 / 3 |
| Hits taken | 41 |
| Damage taken | 242 |
| Swings | 80 |
| Swings that landed | 39 (49%) |
| Hits landed | 44 (one swing can hit two) |
| Missed swings | 41, mean gap 1.52, mean aim 0.12 |
| Blinks | 10 |
| Most enemies at once | 4 |
| First hit taken | 0.8 s |
| First kill | 5.8 s |
| Longest time without a kill | 15.7 s |
| Wave times | wave 2: 29.1 s, wave 3: 9.2 s |
| Essence earned | 90 |
| Essence spent | 60 |
| Essence left | 30 |
| Upgrades bought | BLADES LV 1, IRON SKIN LV 1 |
| Pause test | paused 0.3 s at 4.0 s, moved 0.00 units while paused |
| Downs at | 16.2 s, 39.2 s |

## Review

- Close run: the player went down 2 times.
- Missed swings often pointed away from the enemy: mean aim 0.12 (1.0 is straight at it).
- The first enemy reached the player before the first kill.
- The run ended with 30 essence unspent.

