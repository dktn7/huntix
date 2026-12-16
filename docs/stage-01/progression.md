# Boss rank, drops and zone scaling

Branch `dev`, on top of the VRAEL boss pass.
Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed.

This pass adds the two progression rules requested for combat:

1. The boss is still **one kill**, but its drop grows with the kill: a fast kill
   with a varied moveset pays more than a slow one.
2. Difficulty and rewards rise **zone by zone**: zone 1 is the baseline and the
   easiest, zone 4 is the hardest and pays the most XP and essence.

## Boss rank (`hunt_grade.gd`)

`HuntGrade` scores the kill on three parts:

| Part | Score |
|---|---|
| Speed: boss fight time | 35 s or less: 3, 55 s or less: 2, 80 s or less: 1, slower: 0 |
| Moveset: different player moves that damaged the boss | 4 moves: 3, 3 moves: 2, 2 moves: 1, 1 move: 0 |
| Clean: downs during the boss fight | 0 downs: 2, 1 down: 1, 2 or more: 0 |

The four moves that count are `light` (J), `heavy` (K), `step` (tap E Shadow
Step) and `trail` (Phantom Trail bleed ticks). A move only counts when it
actually damages the boss, and a repeat counts once.

| Total score | Rank | Extra essence | Extra XP |
|---|---|---|---|
| 6 or more | S | 150 | 250 |
| 4 or 5 | A | 100 | 150 |
| 2 or 3 | B | 50 | 75 |
| 0 or 1 | C | 0 | 0 |

The boss base drop stays 200 essence and 500 XP. The rank bonus is added on
top and scaled with the zone. The boss still counts as the twelfth kill.
Example: waves pay 135 essence (100 essence at zone 4). A rank S kill at zone 1
pays 350 essence (200 + 150) and 750 XP (500 + 250), so the zone clear ends on
485 essence; a rank A kill ends on 435; a rank C kill ends on 335.

`Stage` records the boss fight:

- `boss_fight_time`: seconds from the boss entrance while it is alive.
- `boss_moves`: unique move ids that damaged the boss (`light`, `heavy`,
  `step`, `trail`). `Attack.swung` and `Attack.hit_landed` feed light/heavy,
  `Magic._cast_step` feeds step, and `BleedZone._tick` feeds trail.
- `boss_downs`: player downs while the boss is alive.
- `boss_grade`, `boss_bonus_essence`, `boss_bonus_xp`: set on the kill and
  drawn on the clear splash (`RANK S   +150 ESSENCE   +250 XP`) and as the
  seventh result line (`VRAEL RANK S   +150 ESSENCE   +250 XP`).
- The rank fields reset on `start()`, `stop()`, and when the boss enters.

## Zone curve (`zone_curve.gd`)

| Zone | Enemy health | Enemy damage | XP | Essence |
|---|---|---|---|---|
| 1 | 1.0 | 1.0 | 1.0 | 1.0 |
| 2 | 1.25 | 1.15 | 1.35 | 1.2 |
| 3 | 1.55 | 1.3 | 1.8 | 1.45 |
| 4 | 1.9 | 1.5 | 2.4 | 1.75 |

`Stage.zone` (exported, 1 to 4) selects the row. Stage 01 City Breach stays on
zone 1, so its multipliers are all 1.0. For any other value the stage scales:

- enemy and boss maximum health, then fills the new bar;
- melee enemy attack damage (`Attack.damage_mult`), ranged bolt damage and boss
  attack and fire-pool damage;
- kill essence and XP, rounded to whole numbers, including boss rewards and the
  rank bonus.

`ZoneCurve.clamp_zone` keeps out-of-range numbers inside 1 to 4.
Example: a zone 2 grunt has 100 HP (80 x 1.25), hits 1.15x with its melee and
pays 12 essence (10 x 1.2) and 20 XP (15 x 1.35).

## Files

| File | Status | Role |
|---|---|---|
| `hunt_grade.gd` | new | `HuntGrade` score, rank and bonus rules |
| `zone_curve.gd` | new | `ZoneCurve` multipliers and reward scaling |
| `stage.gd` | changed | `zone`, boss fight tracking, move notes, rank payout, scaled spawns and rewards; `start()` re-enables physics |
| `boss.gd` | changed | `damage_mult` on attacks and pools |
| `fire_pool.gd` | changed | `damage_mult` on ticks |
| `magic.gd`, `bleed_zone.gd` | changed | record Shadow Step and Phantom Trail hits on the boss |
| `hud.gd` | changed | rank line on the result panel and rank bonus on the clear splash; panel grows for 7 lines |
| `tests/zone.gd` | new | 38 checks: rank rules, zone curve, zone 2 grunt scaling in the real scene |
| `tests/boss.gd`, `tests/stage.gd`, `tests/stats.gd` | changed | rank S/A expectations and 7 result lines |
| `tools/playtest_bot.gd` | changed | bots cast Shadow Step; report boss time, moves, rank |
| `tools/capture_boss.gd` | changed | saves `boss-rank.png` after the splash |
| `docs/stage-01/boss-rank.png`, `progression.md` | new | frame and this file |

## Tests

All 19 suites pass (exit 0, no failures):

`zone` 38, `boss` 64, `stage` 51, `stats` 52, `audio` 69, `cards` 103,
`magic` 95, `upgrades` 70, `health` 43, `depth` 44, `attack` 22, `enemy` 18,
`enemy_ai` 26, `facing` 8, `game_flow` 21, `pause` 27, `title` 30,
`settings` 44, `route` exit 0.

Bot playtests (real scene, injected keys):

| Profile | Result | Time | Boss time | Moves that hit | Rank | Essence |
|---|---|---|---|---|---|---|
| `aggressive` | ZONE CLEAR | 45.2 s | 10.4 s | heavy, light, step, trail | S (+150, +250 XP) | 485 |
| `cautious` | ZONE CLEAR | 90.4 s | 38.0 s | light, step | A (+100, +150 XP) | 435 |
| `masher` | STAGE FAILED | 63.6 s | never reached | - | - | 0 |

The bots now cast Shadow Step when a target is within 5.5 m and the spell is
ready. The aggressive bot picked Phantom Trail, so all four moves scored.

## Frames

Captured and viewed with Mesa llvmpipe, OpenGL 3, 1280 x 720, dummy audio:

- `boss-clear.png`: clear splash with `VRAEL DEFEATED` and
  `RANK A   +100 ESSENCE   +150 XP` under it.
- `boss-rank.png`: result panel with the rank line and `ESSENCE 435`.

## Not changed

Movement and environment gaps from `audit.md` are still open. Enemy archetype
data (ranged fire patch, bruiser Shove) and the level cap of 3 are unchanged.
