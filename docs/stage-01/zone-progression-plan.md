# Zone progression implementation plan

Status: plan ready. Defaults settled. No code yet. Branch `feat/progression`.
Design source: [zone-progression.md](zone-progression.md).

## Settled defaults

1. **Starting weapon.** Twin Curved Daggers is always kept. It has the base
   stats, no roll, is not one of the 12 archetypes, does not count for the drop
   pool, and starts in slot 1. Owned weapons are never lost. A failed run loses
   no weapon because only the zone boss drops one. Future in-zone drops would
   be lost on a failed run.
2. **Zones 2 to 4 content.** Each zone is its own world: its own waves, enemy
   mix, boss, art and name. Zone 2 is not a scaled copy of zone 1. Progression
   reads a zone table (id, name, stage scene, tier, shop price, speed
   cutoffs), and `ZoneCurve` still sets the per-zone multipliers. Zones 2 to 4
   need their own content before they are playable; that content is not in
   this pass. Build the code data-driven and test with placeholder zone data
   until the content lands.
3. **XP carry.** Level and XP are saved with the climb at the hub and carried
   into each new zone. XP does not reset on zone clear. Wave kills pay XP;
   the boss pays 0 XP. Reaching level 2 to 13 gives one card pick each, once
   per level, 12 picks in all.
4. **Replay level-ups.** A cleared-zone replay pays Marks and drops only. It
   gives no XP and no card picks, so it cannot level up.
5. **Rank cutoffs and inputs.** Zone time runs from stage start to the boss
   death. Speed cutoffs live in the zone table because each zone has its own
   length. Zone 1 first pass: 90 s or less is 3 points, 150 s or less is 2,
   240 s or less is 1, slower is 0. Zones 2 to 4 get cutoffs when their
   stages are playable. Clean: two or more downs is 0, one down is 1, no
   downs is 2, and no downs with damage taken at 20% of max HP at zone start
   or less is 3. Style counts the kinds that landed or cast:
   light, heavy, Shadow Step, Phantom Trail, Shadow Clone. One kind is 0, two
   is 1, three is 2, four or more is 3. Cutoffs are tuned after test runs.
6. **Two ranks at clear.** The zone clear screen shows `ZONE RANK` for the
   zone grade and `BOSS RANK` for `HuntGrade`. Marks use the zone rank. Drop
   tier odds and buff floor use the boss rank.
7. **Drop odds below the top tier.** S is 70% top tier and 30% lower tiers, A
   is 50/50, B is 30/70, C is 15/85. Lower tiers share their part evenly,
   before the step-down rule for owned tiers. Shop rolls have no rank, so
   their buff floor is 0% (full buff range).
8. **Shop stock.** The shop lists every unowned archetype, one rolled entry
   each, rolled once per hub visit. A bought entry leaves the list. When all
   12 are owned, the shop shows an empty state. Marks left over are kept.
9. **Slot edits.** The player can move a weapon back to the armory, which
   empties its slot. The active slot cannot stay empty: emptying it makes the
   other filled slot active. If both slots become empty, the starting weapon
   fills slot 1 and becomes active. A new weapon fills the first empty slot;
   if both slots are full, it stays in the armory unequipped. A new climb
   starts with the starter in slot 1 and slot 1 active.
10. **Save scope.** Saved fields: Marks, owned weapon items (archetype id,
    roll, buffs, source, origin zone), slot 1, slot 2, active slot, level, XP,
    cards with ranks, cleared zones, unlocked zone and climb-complete flag.
    Save on every hub entry and after every hub change (slot edit, shop buy).
    There is no mid-zone save: quitting during a zone returns to the last hub
    save. A new climb resets progression but keeps settings. Headless runs
    keep their own file.
11. **Stacking order and rounding.** Roll applies first, then buffs, then flat
    upgrade bonuses, then cards. Damage = ((base × (1 + roll%) × (1 + buff%))
    + BLADES flat) × Sharpened Edge. Cooldown = base × (1 + roll%) ×
    (1 + Quick or Driven), floor 0.1 s. Reach = base × trait × (1 + Long
    Reach%). Mana per light hit = base + Siphoning. Shadow Step damage = 30 +
    Umbral. Clone cooldown = card value (9, 5 or 3 s) + Veiled, floor 1.0 s.
    Max HP = 100 + Iron Skin card + Vital buff + IRON SKIN upgrades + weapon
    trait (-15 for Void Reapers). Roll offset is rounded to 0.1%. Gameplay
    uses full float values; display rounds damage to 0.1 and Marks to a whole
    number after the zone multiplier.
12. **Weapon sprites.** Code uses one placeholder sprite per archetype until
    art arrives, with a sprite path field per archetype. Drop card, armory and
    slots read that field, so real per-archetype art drops in later with no
    logic change. Art is outside this pass.

## Steps

1. **Data model.** Add weapon archetypes (12 rows), roll rules, buff table,
   effective stats, and serialization. Add a progression state object for
   Marks, cleared zones, owned weapons, slots, active slot, level, XP, cards.
2. **Save.** Extend `SaveData` for the progression state. Keep the headless
   path. Add load/save and reset.
3. **Levels and cards.** Move to 13 levels and per-zone thresholds. Add card
   ranks 1 and 2, 12 picks across the climb, rank 2 offers and carry across
   zones. Replays give no XP and no picks.
4. **Zone rank and Marks.** Add zone tally (time, downs, damage taken, move
   kinds) and zone grade. Remove boss XP and the rank XP bonus. Pay Marks with
   the zone multiplier.
5. **Weapon stats in combat.** Apply the active slot weapon (stats, trait,
   buffs) in `Attack`, `Magic`, health and `Upgrades`. Remove hardcoded
   weapon numbers as the source of truth.
6. **Boss drop and shop.** Add unowned-pool roll, rank odds, buff floor, tier
   step-down, Marks fallback, and shop stock and buy rules.
7. **Hub and flow.** Add the hub scene with level, XP, Marks, cards, skills,
   zone list, Armory and Shop. Route title, zone start, clear, fail and replay
   through the hub. Show zone rank, boss rank, Marks and the drop card.
8. **Tests and docs.** Add the suites below, then update README and docs after
   the code passes.

## Files to change

| File | Change |
|---|---|
| `save_data.gd` | Save and load Marks, armory weapons, slots, active slot, level, XP, cards, cleared zones, unlock flag |
| `levels.gd` | Level cap 13, per-zone cumulative thresholds, carry API |
| `cards.gd` | Rank 1 and 2 cards, rank 2 offers, pick count, save/restore, no picks on replay |
| `card_screen.gd` | Show rank and rank 2 values |
| `attack.gd` | Light/heavy damage, cooldowns and reach from weapon; apply roll, trait, buffs, BLADES then card |
| `magic.gd` | Mana per light hit, Shadow Step damage and clone cooldown from weapon buffs |
| `health.gd` / `dabik.gd` | Max HP change from weapon trait and buffs |
| `upgrades.gd` | Compose HP bonus with cards and weapon; keep BLADES flat order |
| `stage.gd` | Zone 1 to 4 runs, carried level/cards/weapon, zone tally, boss XP 0, no XP on replay, drop on boss kill, finish payload |
| `hunt_grade.gd` | Stop boss XP bonus use; expose boss rank for drop odds |
| `run_stats.gd` | Track zone damage taken and move kinds |
| `hud.gd` | Result screen with zone rank, boss rank, Marks and drop card |
| `game_state.gd` | Flow title to hub to zone to hub; save on hub entry |
| `title.gd` | Enter the Hunt goes to hub; continue saved climb |
| `zone_curve.gd` | Zone name, tier and shop price helper |
| `README.md` | Update after code passes |

## New files

| File | Purpose |
|---|---|
| `weapons.gd` | Archetype table, buff table, stat roll, effective stats, item to/from dictionary |
| `progression.gd` | Climb state: Marks, owned weapons, slots, active slot, level, XP, cards, cleared zones; save/load bridges |
| `drops.gd` | Boss drop roll (rank odds, buff floor, unowned pool, Marks fallback) and shop stock/buy |
| `zone_grade.gd` | Zone score parts, grade and Marks payout |
| `zones.gd` | Zone table: id, name, stage scene, tier, shop price, speed cutoffs; placeholder rows for zones 2 to 4 until their content exists |
| `hub.gd` + `hub.tscn` | Hub screen and input |
| `armory_screen.gd` | Slots, active slot, owned list, weapon card and diff |
| `shop_screen.gd` | Stock list, item card, buy action, Marks display |
| `drop_card.gd` | Boss drop panel with sprite, stats, buffs and NEW mark |

## Test suites to add

| Suite | Cover |
|---|---|
| `tests/weapons.gd` | 12 rows and stats, roll ranges by tier, buff count and no duplicate buffs, buff value floors, effective stats and stacking order, serialization round trip, slot rules, emptying slots, active slot fallback |
| `tests/drops.gd` | Tier odds by boss rank and even lower split, buff floor by rank, tier step-down, unowned-only picks, 25 Marks fallback, shop lists only unowned, buy leaves stock, empty shop, shop roll stats/buffs |
| `tests/zone_grade.gd` | Each score part at 0 to 3, cutoffs S/A/B/C, Marks table and zone multipliers, rounding, failed run pays 0 |
| `tests/hub.gd` | Hub opens after clear and fail, zone unlocks, level/XP/cards/Marks shown, armory equip and active slot, slot emptying, shop buy and spend, title to hub |
| `tests/progression_save.gd` | Save and load all progression fields, source and origin zone, headless path, reset and new climb, owned archetype cap, no mid-zone save |

## Existing suites to extend

- `tests/cards.gd`: rank 2 offers, 12 picks, carried cards, no picks and no XP on replay.
- `tests/stage.gd`: boss pays 0 XP, zone tally, finish payload, fail returns 0 Marks.
- `tests/boss.gd`: rank still grades, no XP bonus.
- `tests/attack.gd` and `tests/magic.gd`: weapon stats, trait reach, buffs, stacking order.
- `tests/upgrades.gd`: HP stacking with Iron Skin and weapon HP change.
- `tests/title.gd` and `tests/game_flow.gd`: new title to hub to zone flow.
- `tests/zone.gd`: zone difficulty with carried weapons.
- Bots `tools/playtest_bot.gd`: add per-zone runs and rank readings after balance is in.
