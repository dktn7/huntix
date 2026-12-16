# Essence and upgrades

Branch `feature/essence`, cut from `feature/run-stats` in its own worktree.
Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed. No sprite, scale, position or shader was touched.

Phase 5 of the plan. Kills now pay essence into a wallet for the run, and the
player spends it on two upgrades with keys 1 and 2. The HUD shows the wallet
and the two prices, and the result panel adds an `ESSENCE` line with the
essence earned in the run.

## What was added and changed

| File | Status | Role |
|---|---|---|
| `essence.gd` | new | Class `Essence`: the spendable wallet of one run |
| `upgrades.gd` | new | Class `Upgrades`: two upgrades, prices, level effects, keys 1 and 2 |
| `enemy.gd` | changed | New export `essence_reward`, default 10; later per-kind rewards 10, 15 and 30 in the three enemy scenes (see `docs/stage-01/magic.md`) |
| `stage.gd` | changed | Finds the `Essence` and `Upgrades` children; pays kills; resets both |
| `run_stats.gd` | changed | New value `essence_earned` and `add_essence(value)` |
| `city_breach.tscn` | changed | `Essence` and `Upgrades` nodes under `Stage` |
| `hud.gd` | changed | Essence plate on the left; `ESSENCE` line on the result panel; panel 222 → 244 pixels tall |
| `tests/upgrades.gd` | new | Headless checks for essence, upgrades, keys, HUD and resets |
| `tests/stats.gd` | changed | Six panel lines; essence record and panel checks |
| `tests/stage.gd` | changed | Panel line count 5 → 6 |
| `docs/stage-01/stage-wave.png` | changed | New frame with the essence plate, viewed |
| `docs/stage-01/stage-clear.png` | changed | New frame with the six-line panel, viewed |
| `docs/stage-01/run-stats.md` | changed | Note that phase 5 adds the sixth panel line |
| `README.md` | changed | Essence and upgrade text, two control rows, the new test |

## Essence (`essence.gd`)

A `Node` named `Essence` under `Stage`. It only holds the balance and checks
the price; the reward belongs to the enemy and the prices belong to `Upgrades`.

| Value | Start | Meaning |
|---|---|---|
| `amount` | 0 | Spendable essence in this run |

Signals: `changed(amount)`, emitted on a gain, a spend and a reset;
`gained(amount)`, emitted when a kill pays.

Functions: `add(value)`, `can_afford(cost)`, `spend(cost)`, `reset()`.

## Upgrades (`upgrades.gd`)

A `Node` named `Upgrades` under `Stage`. It reads the sibling `Essence` and the
player at `../../Dabik` (`Attack`, `Health`). It stores the base values at ready
and restores them in `reset()`.

| Id | Key | Title | Effect per level | Cost level 1 / 2 / 3 |
|---|---|---|---|---|
| `blades` | 1 | BLADES | Light damage +4, heavy damage +8 | 30 / 60 / 90 essence |
| `iron` | 2 | IRON SKIN | Maximum health +25 and current health +25 | 30 / 60 / 90 essence |

The maximum level is 3. The base player values are light 12, heavy 26 and 100
health, so the top levels give light 24, heavy 50 and 175 maximum health.

`buy(id)` fails and changes nothing when the id is unknown, the upgrade is at
level 3, the wallet is short, or the stage is not running. Keys 1 and 2 (and
keypad 1 and 2) call `buy` during the run. Signals: `bought(id, level)` and
`changed`.

## How a run is fed

| Event | Source | Result |
|---|---|---|
| Run starts or stops | `Stage.start()`, `Stage.stop()` | `Essence.reset()`, `Upgrades.reset()`, `RunStats.reset()` |
| An enemy dies | `Stage._on_enemy_died` | `Essence.add(essence_reward)`, `RunStats.add_essence(essence_reward)` |
| A buy succeeds | `Upgrades.buy` | `Essence.spend(cost)`, level +1, base values plus bonuses |

The wallet, the levels and the earned record are for one run only. A scene
reload starts at zero essence, level 0 and the base stats. There is no save
file yet.

## HUD

A new dark plate under the health bar shows `ESSENCE <amount>` and two lines:
`1  BLADES LV <level>  <price>` and `2  IRON SKIN LV <level>  <price>`. A
maxed line reads `MAX` instead of the level and price. The line is gold when
the next level is affordable, violet when maxed and muted otherwise.

The result panel now has six lines: kills, time, downs, damage dealt, damage
taken and essence earned. It is 244 pixels tall, up from 222.

## Checks run

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/upgrades.gd
godot --headless --fixed-fps 60 --script tests/stats.gd
godot --headless --fixed-fps 60 --script tests/stage.gd
godot --headless --fixed-fps 60 --script tests/enemy.gd
godot --headless --fixed-fps 60 --script tests/attack.gd
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/game_flow.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
godot --headless --fixed-fps 60 --script tests/depth.gd
godot --headless --fixed-fps 60 --script tests/route.gd
```

Results:

| Suite | Result |
|---|---|
| import | 0 errors |
| `tests/upgrades.gd` | 70 pass, exit 0 |
| `tests/stats.gd` | 49 pass, exit 0 |
| `tests/stage.gd` | 43 pass, exit 0 |
| `tests/enemy.gd` | 16 pass, exit 0 |
| `tests/attack.gd` | 22 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/game_flow.gd` | 21 pass, exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |
| `tests/route.gd` | exit 0 |

`tests/upgrades.gd` runs the real scene with enemies frozen. It checks: the
wallet and levels start empty, kills pay 10 essence into both the wallet and
the record, a short wallet refuses a buy, buying BLADES raises light 12 → 16
and heavy 26 → 34, buying IRON SKIN raises health 100 → 125, prices rise 30 →
60 → 90, keys 1 and 2 buy through real input events, level 3 shows `MAX` and
refuses more, HUD lines follow the wallet, a stop resets the wallet, record,
levels and base stats, a stopped stage refuses a buy, and a loaded scene
starts fresh.

Frame capture, Mesa llvmpipe, 1280 × 720, dummy audio:

```sh
DISPLAY=:0 godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_stage.gd
```

`stage-wave.png` shows the left plate with `ESSENCE 0`, `1  BLADES LV 0  30`
and `2  IRON SKIN LV 0  30`. `stage-clear.png` shows the same plate with
`ESSENCE 90` and the six-line panel ending in `ESSENCE 90` with room for
`R RESTART`. The capture sets `max_deaths` to 99 for speed; the real stage
shows `0 / 3`.

## Unverified

- The plate and panel still use the default font. A wallet with four or more
  digits widens the text only; the plate is fixed at 245 pixels wide.
- Keys 1 and 2 have no gamepad binding. The pad has no free button that is not
  already used by move, jump, blink, attack, pause or restart.
- No physical keyboard or phone was used. The key checks inject input events.
