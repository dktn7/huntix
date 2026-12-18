# Level-up cards (rank 1 and rank 2)

Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed. No sprite, scale, position or shader was touched.

The card pool holds 9 cards. Each card has rank 1 and rank 2, so 18 ranks cover
the 12 picks of a climb. The climb rules live in
[zone-progression.md](zone-progression.md).

## Picks and carry

- Each climb has 12 picks, 3 per zone for zones 1 to 4, one per level-up from
  level 2 to level 13. Level cap is 13. See the thresholds in
  `zone-progression.md`.
- A pick opens at once when `Levels` emits `leveled`, even mid-wave. The card
  screen pauses the game tree while it is open. Esc and R do nothing while a
  pick is open; the player must pick a card.
- A pick offers up to three different legal cards at that level: an unowned
  card at rank 1, or an owned rank 1 card at rank 2. A card at rank 2 is not
  offered again. Clone cards (`Lingering Shade`, `Veiled Shade`) enter the pool
  at level 3; the other cards enter at level 1.
- Picking a rank 1 offer adds the card to `owned`. Picking a rank 2 offer
  raises that owned card from rank 1 to rank 2.
- Cards and ranks stay for the whole climb, across zones 1 to 4, through the
  hub. Entering a zone uses the carried level, XP and cards. Cleared-zone
  replays pay no XP and no card picks. A new climb clears all cards and ranks.
  Status: rank 1, rank 2 and the offer rules are in `cards.gd` now; hub carry
  and saving land with the hub and save pass. In the stage-only build,
  `Stage.stop()`, `Stage._finish` and a scene reload still reset the cards.

## Cards

Rank values match `cards.gd`.

| Card | Kind | Min level | Rank 1 | Rank 2 |
|---|---|---|---|---|
| Sharpened Edge | POWER | 1 | +12% attack damage | +24% attack damage |
| Swift Soles | MOBILITY | 1 | +12% movement speed | +24% movement speed |
| Iron Skin | SURVIVAL | 1 | +20 max HP, restore 20 HP | +40 max HP, restore 40 HP (total) |
| Mana Shard | ARCANE | 1 | +30 max mana, restore 30 mana | +60 max mana, restore 60 mana (total) |
| Phantom Trail | SPELL MOD | 1 | 2 s bleed zone, 6 damage every 0.5 s | 2.5 s bleed zone, 9 damage every 0.5 s |
| Double Blink | SPELL MOD | 1 | 2 Shadow Step charges | 3 Shadow Step charges |
| Soul Siphon | SPELL MOD | 1 | Shadow Step restores 8 HP | Shadow Step restores 16 HP |
| Lingering Shade | SPELL MOD | 3 | Shadow Clone taunts 5 s (3 s + 2 s) | Shadow Clone taunts 7 s (3 s + 4 s) |
| Veiled Shade | SPELL MOD | 3 | Shadow Clone cooldown 5 s | Shadow Clone cooldown 3 s |

- Sharpened Edge multiplies light and heavy swing damage (`Attack.damage_mult`,
  rank 1 = 1.12, rank 2 = 1.24). Swift Soles raises movement speed (`speed_mult`,
  rank 1 = 1.12, rank 2 = 1.24).
- Iron Skin adds 20 max HP and restores 20 HP per rank: 20 at rank 1, 40 total
  at rank 2. The bonus goes through `Upgrades.bonus_health`, so a later IRON
  SKIN purchase keeps it. Mana Shard adds 30 max mana and restores 30 mana per
  rank: 30 at rank 1, 60 total at rank 2.
- Phantom Trail leaves a `BleedZone` violet disc on the deck, added to the
  scene root and freed at the end of its duration or when the stage stops.
  Every live enemy within 1.5 m takes the tick damage every 0.5 s. Damage is
  credited to Dabik, so a bleed kill pays XP and essence. It does not push or
  stagger enemies.
- Double Blink keeps the cooldown closed while a charge remains. The cooldown
  starts after the last charge, and all charges return when it ends.
- Soul Siphon heals on each Shadow Step, capped at max HP.
- Lingering Shade raises `Magic.clone_long_bonus` (2 s at rank 1, 4 s at rank
  2) and Veiled Shade lowers `Magic.clone_fast_cooldown` (5 s at rank 1, 3 s
  at rank 2). Both need Shadow Clone, which unlocks at level 3.

`cards.gd` holds `CARDS` (name, kind, rank 1 `description`, rank 2
`description2`), `ALL` (9 ids), `MIN_LEVEL`, `OFFER_SIZE` (3), `MAX_RANK` (2),
`owned` (one entry per card), `ranks` (id to 1 or 2), `choices` and
`choice_ranks` (same order). `offer_for(level)` builds the legal choices and
shuffles them with `cards.rng`; `pick(index)` applies rank 1 or the rank 2
upgrade; `description_of(id, rank)` returns rank text; `choice_rank(index)`
returns the offered rank.

## Card screen

`CardScreen` is a `Control` under `HUD` (after `PauseMenu`, before `Title`)
drawn in the HUD style:

- Dim overlay over the live scene, then `LEVEL UP` / `LEVEL <n>` /
  `CHOOSE ONE CARD`.
- Three cards in a row with a short staggered rise (80 ms apart) and a 0.2 s
  fade in. Each card shows its kind label (`POWER`, `MOBILITY`, `SURVIVAL`,
  `ARCANE` or `SPELL MOD`), the pick number 1-3, the card name, a rule and the
  effect text. A rank 2 offer adds `RANK II` to the label, ` II` to the name
  and shows the rank 2 text.
- The selected card lifts 8 px, gets a violet glow and 2 px border and a
  `> SELECTED` line. The other cards keep a thin border.
- A read-only `YOUR BUILD` panel under the cards shows the owned card names
  (with ` II` for rank 2 cards) and the current level, HP, mana, damage
  multiplier and speed multiplier.
- Footer: `A / D   SELECT      ENTER   PICK     1 / 2 / 3   QUICK PICK`.
- The level-up HUD flash is cleared when a pick opens, so it does not sit behind
  the card screen.

Controls:

| Action | Keyboard | Gamepad |
|---|---|---|
| Move the pick | Left / Right or A / D | D-pad left / right |
| Confirm the selected card | Enter or keypad Enter | A / south |
| Quick pick card 1, 2 or 3 | 1, 2 or 3 (keypad too) | - |

Input is ignored during the 0.12 s entrance animation, so an attack (J) or jump
(Space) press from the fight cannot pick a card by accident. J and Space are
not confirm keys for the same reason. Moving plays `menu_move`; picking plays
`menu_confirm`.

## HUD

- Shadow Step's HUD line shows the charges while Double Blink is owned:
  `E  SHADOW STEP  x3`, `x2`, `x1`, `x0` (x3 with rank 2). The line refreshes
  on cast and when the cooldown refills the charges.
- The pause Controls sheet has a `CARDS` row: `A / D, ENTER` / `D-PAD, A`.

## Files

| File | Role |
|---|---|
| `cards.gd` | Card table, rank 1 and 2 text, legal offers, `choice_ranks`, `pick`, `rank_of`, `reset`, effects |
| `card_screen.gd` | Pauses the tree, draws and animates the cards, rank labels and build panel, handles input |
| `magic.gd` | Spell card values per rank: trail damage and duration, charges, siphon heal, clone duration and cooldown |
| `bleed_zone.gd` | Bleed disc with damage and duration passed in by Phantom Trail |
| `attack.gd`, `dabik.gd` | `damage_mult` (Sharpened Edge) and `speed_mult` (Swift Soles) |
| `upgrades.gd` | `bonus_health` and `add_max_health_bonus()` so a later IRON SKIN keeps the Iron Skin card |
| `stage.gd` | Finds `Cards`; opens picks on level-up; resets cards on start, stop and finish |
| `game_state.gd` | Ignores pause and restart while a card pick is open |
| `hud.gd` | Clears the level flash on a pick; shows Shadow Step charges; refreshes on card changes |
| `pause_menu.gd` | CARDS row on the controls sheet |
| `tests/cards.gd` | Checks picks, rank 2 offers, all 9 rank 2 values, HUD values and reset |
| `tests/weapons.gd` | Weapon data, rolls, buffs, effective stats and slots (no card checks) |

## Checks run

| Check | Result |
|---|---|
| `tests/cards.gd` | 163 pass, exit 0 |
| `tests/magic.gd` | exit 0, 0 failures |
| `tests/upgrades.gd` | exit 0, 0 failures |
| `tests/stage.gd` | exit 0, 0 failures |
| `tests/boss.gd` | exit 0, 0 failures |

## Unverified

- The rank 2 card screen text and `RANK II` label were checked by tests only,
  not viewed in a window.
- Card carry across zones, hub card list and saving cards and ranks are not
  implemented yet; they belong to the hub and save pass.
- Rank 1 and rank 2 balance was checked by tests only, not by a human playtest.
