# Level-up cards (pick one of three)

Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed. No sprite, scale, position or shader was touched.

This pass adds the legacy pick-one-of-three card screen from
`docs/CARDSCREEN.md` and `docs/PROGRESSION.md`, compressed to the two card
levels of the Stage 01 run.

## When a pick opens

| Level | XP | Card offer | Other reward |
|---|---|---|---|
| 2 | 60 | Sharpened Edge, Swift Soles, Iron Skin | +20 max mana and a refill |
| 3 | 160 | Phantom Trail, Double Blink, Soul Siphon | +20 max mana, a refill, Shadow Clone |

The stage is one short run, so a pick opens at once when `Levels` emits
`leveled`, not after the wave clears. The card screen pauses the game tree
(`get_tree().paused = true`) while it is open; the stage clock, mana, enemies
and cooldowns stop. `GameState` ignores Esc and R while a pick is open, and
Esc does not close the screen: the player must pick a card. `Stage.stop()`,
a new run and a scene reload close the pick and clear the cards. `Stage._finish`
does the same.

A card can be owned once per run. Owned cards leave the offer pool, so no pick
shows a duplicate. All cards are cleared by `Stage.start()`, `Stage.stop()`,
`Stage._finish` and a scene reload.

## Cards

### Level 2 — stat cards (legacy `GENERIC_STAT_CARDS`)

| Card | Kind | Effect |
|---|---|---|
| Sharpened Edge | Power | +12% attack damage this run (multiplies light and heavy swings) |
| Swift Soles | Mobility | +12% movement speed this run |
| Iron Skin | Survival | +20 max HP and restore 20 HP |

Iron Skin uses 20 HP instead of the legacy 120: the legacy card adds 13% of
Dabik's 900 base HP, so 13% of this build's 100 base HP is 13, rounded to 20 to
match the existing +25 IRON SKIN upgrade step. The health bonus goes through
`Upgrades.bonus_health`, so a later IRON SKIN purchase keeps the card bonus
(base 100 + 25 per level + 20).

The legacy fourth stat card, Mana Shard, is left out of this pass: level 2
offers the same first three cards as the legacy `getCardChoices`.

### Level 3 — Shadow Step cards (legacy Dabik level 4 `SPELL_MOD_CARDS`)

| Card | Kind | Effect |
|---|---|---|
| Phantom Trail | Spell mod | Shadow Step leaves a violet bleed zone at the landing spot for 2 s. Every live enemy within 1.5 m takes 6 damage every 0.5 s (4 ticks, 24 total). |
| Double Blink | Spell mod | Shadow Step holds 2 charges. The first cast keeps the cooldown closed; the second starts the 3.5 s cooldown; both charges return when it ends. |
| Soul Siphon | Spell mod | Each Shadow Step restores 8 HP, capped at max HP. |

The legacy descriptions are shorter ("Shadow Step leaves a stronger bleed
opening", "Blink sharpens mobility and cooldown flow", "Blinking feeds survival
through lifesteal"). This build implements the effects written in the legacy
`PROGRESSION.md` table (bleed zone for 2 s, two blinks before cooldown, 8 HP per
blink) so every card changes how the spell plays.

A `BleedZone` is a flat unshaded violet cylinder mesh on the deck, added to the
scene root and freed after 2 s or when the stage stops. Damage is credited to
Dabik, so a bleed kill pays XP and essence like any other kill. It does not push
or stagger enemies.

## Card screen

`CardScreen` is a `Control` under `HUD` (after `PauseMenu`, before `Title`) drawn
in the HUD style:

- Dim overlay over the live scene, then `LEVEL UP` / `LEVEL <n>` / `CHOOSE ONE CARD`.
- Three cards in a row with a short staggered rise (80 ms apart) and a 0.2 s
  fade in. Each card shows its kind label (`POWER`, `MOBILITY`, `SURVIVAL` or
  `SPELL MOD`) in an accent colour, the pick number 1-3, the card name, a rule
  and the full effect text.
- The selected card lifts 8 px, gets a violet glow and 2 px border and a
  `> SELECTED` line. The other cards keep a thin border.
- A read-only `YOUR BUILD` panel under the cards shows the owned card names
  and the current level, HP, mana, damage multiplier and speed multiplier.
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
not confirm keys for the same reason: the level 3 pick opens in the middle of a
fight, unlike the legacy pick that waited for the wave to clear. Moving plays
`menu_move`; picking plays `menu_confirm`.

## HUD

- Shadow Step's HUD line shows the charges while Double Blink is owned:
  `E  SHADOW STEP  x2`, `x1`, `x0`. The line refreshes on cast and when the
  cooldown refills the charges.
- The pause Controls sheet has a new `CARDS` row: `A / D, ENTER` / `D-PAD, A`.

## Files

| File | Status | Role |
|---|---|---|
| `cards.gd` | new | `Cards`: card text, offers per level, owned list, `offer_for`, `pick`, `reset` and the card effects |
| `card_screen.gd` | new | `CardScreen`: pauses the tree, draws and animates the three cards and the build panel, handles the pick input |
| `bleed_zone.gd` | new | `BleedZone`: 2 s violet disc that ticks 6 damage every 0.5 s |
| `magic.gd` | changed | Phantom Trail zone, Double Blink charges, Soul Siphon heal, `max_step_charges()` |
| `dabik.gd` | changed | `speed_mult` for Swift Soles |
| `attack.gd` | changed | `damage_mult` for Sharpened Edge |
| `upgrades.gd` | changed | `bonus_health` and `add_max_health_bonus()` so a later IRON SKIN keeps the Iron Skin card |
| `stage.gd` | changed | Finds `Cards`; resets cards on start, stop and finish |
| `game_state.gd` | changed | Ignores pause and restart while a card pick is open |
| `hud.gd` | changed | Clears the level flash on a pick; shows Double Blink charges; refreshes on card changes |
| `pause_menu.gd` | changed | Adds the CARDS row to the controls sheet |
| `city_breach.tscn` | changed | `Cards` under `Stage` (script 23); `CardScreen` under `HUD` (script 24) |
| `tests/cards.gd` | new | 103 headless checks for the picks and all six cards |
| `tests/magic.gd` | changed | Takes the first card at level 2 and level 3 so the later checks run |
| `tests/stage.gd`, `tests/stats.gd`, `tests/audio.gd` | changed | Take the first card when a run clears wave 1, so those suites keep testing their own subject |
| `tools/playtest_bot.gd` | changed | Picks a profile card with real key presses and reports the cards picked |
| `tools/capture_cards.gd` | new | Renders the level 2 and level 3 card screens |
| `docs/stage-01/cards-level2.png`, `cards-level3.png` | new | Visual check frames |
| `docs/stage-01/magic.md`, `README.md` | changed | Link to this note, controls, test list |

## Checks run

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/cards.gd
godot --headless --fixed-fps 60 --script tests/magic.gd
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
godot --headless --fixed-fps 60 --script tests/depth.gd
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/attack.gd
godot --headless --fixed-fps 60 --script tests/enemy.gd
godot --headless --fixed-fps 60 --script tests/enemy_ai.gd
godot --headless --fixed-fps 60 --script tests/game_flow.gd
godot --headless --fixed-fps 60 --script tests/stage.gd
godot --headless --fixed-fps 60 --script tests/stats.gd
godot --headless --fixed-fps 60 --script tests/upgrades.gd
godot --headless --fixed-fps 60 --script tests/title.gd
godot --headless --fixed-fps 60 --script tests/pause.gd
godot --headless --fixed-fps 60 --script tests/settings.gd
godot --headless --fixed-fps 60 --script tests/audio.gd
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=aggressive
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=cautious
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=masher
```

Results:

| Suite | Result |
|---|---|
| import | 0 errors |
| `tests/cards.gd` | 103 pass, exit 0 |
| `tests/magic.gd` | 95 pass, exit 0 |
| `tests/route.gd` | exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/attack.gd` | 22 pass, exit 0 |
| `tests/enemy.gd` | 18 pass, exit 0 |
| `tests/enemy_ai.gd` | 26 pass, exit 0 |
| `tests/game_flow.gd` | 21 pass, exit 0 |
| `tests/stage.gd` | 43 pass, exit 0 |
| `tests/stats.gd` | 49 pass, exit 0 |
| `tests/upgrades.gd` | 70 pass, exit 0 |
| `tests/title.gd` | 30 pass, exit 0 |
| `tests/pause.gd` | 27 pass, exit 0 |
| `tests/settings.gd` | 44 pass, exit 0 |
| `tests/audio.gd` | 69 pass, exit 0 |
| bot aggressive | STAGE CLEAR, 42.9 s, 11 kills, 1 down, Sharpened Edge then Phantom Trail |
| bot cautious | STAGE CLEAR, 35.7 s, 11 kills, 0 downs, Iron Skin then Soul Siphon |
| bot masher | STAGE FAILED, 63.6 s, 0 kills, 3 downs |

`tests/cards.gd` runs the real scene. It checks: the scene has `Cards` and the
card screen; each card level offers three cards with the legacy names; four
grunt kills reach level 2 and open the pick; the three stat cards are offered;
the screen pauses the tree without opening the pause menu and stops the stage
clock; Esc does not close it; an Enter press during the 0.12 s entrance is
ignored; Right, D, Left and D move the selection and play the move sound; Enter picks Iron Skin (120 / 120 health, HUD `120 / 120`, card
owned, game resumed, confirm sound); 130 XP and 145 XP open no card; ten kills
reach level 3 and open the spell pick with the three Shadow Step cards while
Shadow Clone still unlocks and max mana is 160; R and Esc do nothing while the
pick is open; Enter picks Soul Siphon and a Shadow Step on a bruiser strikes 30
and heals 8 HP; a stop clears the cards, spell effects, charges, mana and health
and leaves the game unpaused. On fresh scenes it checks: Phantom Trail leaves
one bleed zone, the first tick at 0.5 s deals 6, the zone frees itself after
2 s and deals its four ticks; Double Blink starts with two charges, casts twice
at once, starts the 3.5 s cooldown only after the second cast, refuses a third
cast, shows `x2`, `x1`, `x0` in the HUD and refills both charges when the
cooldown ends; Sharpened Edge raises the attack multiplier to 1.12 and a light
hit deals 12 x 1.12; owned cards leave the pool; Swift Soles raises speed to
1.12; Iron Skin raises max HP to 120; a later IRON SKIN purchase keeps the +20
card health (145); a stop restores the base attack, speed, health and upgrade.

## Visual check

Rendered 1280 x 720 frames with `tools/capture_cards.gd` on the WSLg display
(OpenGL compatibility renderer, llvmpipe, dummy audio) and inspected them:

- `cards-level2.png`: `LEVEL UP / LEVEL 2 / CHOOSE ONE CARD`, three stat cards
  with Swift Soles selected (lifted, violet glow and border, `> SELECTED`), the
  `YOUR BUILD` panel showing `CARDS NONE` and `LEVEL 2 HP 100 / 100 MANA 140 / 140
  DAMAGE x1.00 SPEED x1.00`, and the footer keys inside the frame. The level-up
  flash no longer shows behind the cards.
- `cards-level3.png`: `LEVEL 3` with the three Shadow Step cards, Double Blink
  selected, and the build panel showing `CARDS Iron Skin` and `HP 120 / 120
  MANA 160 / 160` after the level 2 pick and the level 3 mana refill.

## Unverified

- Checked as still frames, not watched in motion; the 80 ms card stagger and
  0.2 s fade were not viewed as animation.
- Gamepad D-pad and A were not used on a physical controller; the actions are
  registered the same way as the pause menu actions.
- No physical keyboard was used; tests and capture inject key events.
- No mouse hover or click on cards; the legacy hover tooltip is not in this
  build (the full effect text is always on the card).
- Balance of the six cards and the two picks was checked by tests and bots
  only, not by a human playtest. The bots pick a fixed card per profile.
- Cards are not saved across scenes; they reset every run like essence and
  upgrades.
- The legacy Mana Shard card, spell modification cards for Shadow Clone, and
  upgrade paths are not in this pass.
