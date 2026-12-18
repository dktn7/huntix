# Progression pass: level 4, new cards, longer upgrade tracks

Branch `feat/progression`, cut from `dev`.
Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed. No sprite, scale, position or shader was touched.

This pass closes the level-cap gap in `audit.md`: level 4 opens the last card
pick before VRAEL (B10). It also adds the missing cards and raises the upgrade
track to level 5 (B11), priced so a full track costs the 135 essence of the
wave clear. The boss drop still needs a post-boss use; see Upgrades.

## Hunter levels

`Levels.MAX_LEVEL` is now 4. `XP_TO_REACH` is `{2: 60, 3: 160, 4: 205}`.

| Level | XP | Reward |
|---|---|---|
| 1 | 0 | Shadow Step, 120 max mana |
| 2 | 60 | +20 max mana, refill, stat card pick |
| 3 | 160 | +20 max mana, refill, Shadow Clone, Shadow Step card pick |
| 4 | 205 | +20 max mana, refill, last card pick |

The 11 wave enemies pay 205 XP (60 + 70 + 75), so level 4 arrives on the last
wave kill and the pick sits in the 1.2 s gap before VRAEL enters. The game
pauses while the pick is open, so the boss timer waits. The player now enters
the boss fight with a third card.

Boss XP still lands on the top level: with one zone the run ends at the boss.
Its use comes when the zone loop carries the hunter into zone 2.

## Cards

Every pick shows three different unowned cards the hunter can use at that
level, drawn at random from `Cards.ALL` with `Cards.rng` (Fisher-Yates). The
same seed repeats an offer; `rng.randomize()` at ready makes each run differ.
`Cards.MIN_LEVEL` keeps the two Shadow Clone cards out of level 2 offers,
because Shadow Clone unlocks at level 3. With nine cards, a level 2 offer
draws 3 of 7, a level 3 offer draws 3 of 8, and a level 4 offer draws 3 of the
7 cards left after two picks.

| Card | Kind | From level | Effect |
|---|---|---|---|
| Sharpened Edge | POWER | 1 | +12% attack damage this run |
| Swift Soles | MOBILITY | 1 | +12% movement speed this run |
| Iron Skin | SURVIVAL | 1 | +20 max HP and restore 20 HP |
| Mana Shard | ARCANE | 1 | +30 max mana and restore 30 mana |
| Phantom Trail | SPELL MOD | 1 | Shadow Step leaves a 2 s bleed zone: 6 damage every 0.5 s |
| Double Blink | SPELL MOD | 1 | Shadow Step holds two charges |
| Soul Siphon | SPELL MOD | 1 | Each Shadow Step restores 8 HP |
| Lingering Shade | SPELL MOD | 3 | Shadow Clone taunts for 5 s instead of 3 s |
| Veiled Shade | SPELL MOD | 3 | Shadow Clone cooldown drops from 9 s to 5 s |

Mana Shard is the legacy fourth stat card that `cards.md` left out. `Magic`
now keeps `bonus_mana`, so a later level-up adds its +20 on top of the card.
`CardScreen.ACCENTS` adds the light-blue ARCANE label. The two Shadow Clone
cards use `Magic.mod_clone_long` and `Magic.mod_clone_fast`; `Cards.reset()`
and `Magic.reset()` clear them with the other card effects.

## Upgrades

`Upgrades.MAX_LEVEL` is now 5. Both upgrades cost 20, 25, 30, 30 and 30
essence, so a full track costs 135 essence, the full wave clear of Stage 01.
A player who puts all wave essence into one track reaches level 5 before VRAEL
enters; splitting it between the two tracks leaves a level unaffordable.

| Upgrade | Per level | Level 5 total |
|---|---|---|
| BLADES | +4 light, +8 heavy | light 32, heavy 66 |
| IRON SKIN | +25 max and current health | 225 max health |

The HUD price line and the maxed `MAX` label work unchanged.

**Limit:** the boss drop (350 on a rank S clear) is paid in the same tick as
`_finish`, so it cannot be spent in this single-zone stage. Only the 135 wave
essence is spendable before VRAEL. Making the boss drop useful needs the
multi-zone loop or a post-boss sink.

## Files

| File | Status | Role |
|---|---|---|
| `levels.gd` | changed | max level 4, 205 XP threshold |
| `cards.gd` | changed | Mana Shard, Lingering Shade, Veiled Shade, random offers (`ALL`, `MIN_LEVEL`, `rng`), reset |
| `magic.gd` | changed | `bonus_mana`, `add_max_mana_bonus`, `mod_clone_long`, `mod_clone_fast`, clone duration and cooldown |
| `card_screen.gd` | changed | ARCANE accent |
| `upgrades.gd` | changed | max level 5, costs 20, 25, 30, 30 and 30 (135 a track) |
| `tests/cards.gd` | changed | random offer checks (seed repeat, variation, unlock gating), level 4 pick in a run, every card effect |
| `tests/upgrades.gd` | changed | levels 1 to 5, costs 20, 25, 30, 30 and 30, full track sums to 135, max at 5 |
| `tests/magic.gd` | changed | level 3 now shows the 205 XP threshold, picks a neutral card from a random offer |
| `README.md` | changed | level 4 card pick and level 5 upgrade text |

## Checks

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/cards.gd
godot --headless --fixed-fps 60 --script tests/upgrades.gd
godot --headless --fixed-fps 60 --script tests/magic.gd
```

| Suite | Result |
|---|---|
| `tests/cards.gd` | 140 pass, exit 0 |
| `tests/upgrades.gd` | 95 pass, exit 0 |
| `tests/magic.gd` | 95 pass, exit 0 |
| 18 other suites | pass, exit 0 |

The other suites: `animation` 33, `zone` 38, `boss` 64, `stage` 51, `stats` 52,
`audio` 69, `health` 43, `depth` 44, `attack` 22, `enemy` 18, `enemy_ai` 26,
`facing` 8, `game_flow` 21, `pause` 27, `title` 30, `settings` 44, `route`
exit 0.

Bot playtests (`tools/playtest_bot.gd`, `playtest-*.md` refreshed):

| Profile | Result | Cards picked | Essence left |
|---|---|---|---|
| `aggressive` | ZONE CLEAR, 41.5 s, boss rank S | Sharpened Edge, Double Blink, Mana Shard | 360 |
| `cautious` | ZONE CLEAR, 64.2 s, boss rank A | Iron Skin, Sharpened Edge, Swift Soles | 310 |
| `masher` | STAGE FAILED, 63.6 s | none | 0 |

Both focused bots spent 125 of the 135 wave essence and reached upgrade level 4
(aggressive: BLADES 1, IRON SKIN 1, BLADES 2 to 4; cautious: IRON SKIN 1,
BLADES 1, IRON SKIN 2 to 4). They split the essence between both tracks, so
they stop one level short of 5; the test suite verifies a full 135 essence
track reaches level 5. The unspent amount is almost all the boss drop. The
cards picked differ between the two profiles because each offer is random.

## Not done

- No card screen frame was captured for the level 4 offer. The ARCANE label
  and the new cards were checked by the headless suite only.
- Boss XP and the boss essence drop have no use while Stage 01 is the only
  zone.
- Balance of the new cards and levels 4 and 5 was checked by tests and bots
  only, not by human play.
