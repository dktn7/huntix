# Zone progression, rank, shop and weapon drops (design)

Status: design settled. No code in this pass. Branch `feat/progression`.

Huntix has 4 zones. Each zone is its own run: waves of enemies, then the zone
boss. Clearing a zone returns the player to the hub. The hub is where the
player sees gear, changes the weapon and enters the next zone. The shop spends
Marks. Marks, weapons and the hunter level carry across zones.

The player set these points: 4 separate zones; fresh in-zone run with level
and card picks carrying through the hub; a zone score and rank (S, A, B, C)
from style, speed and damage taken; Marks for a shop; random weapon drops
from the boss with random stats and buffs that fit the zone; an equipment
screen in the hub. The defaults below settle the rest.

## Zone run

- Zones 1 to 4 are separate runs. Each zone is its own world.
- Each run starts fresh in the zone: health, mana and position reset.
- Essence is in-zone only. It resets each zone and pays for the in-zone
  BLADES and IRON SKIN upgrades, as today. The zone 1 wave clear is 135
  essence; `Upgrades` costs 20/25/30/30/30 per track.
- Clear a zone by killing its boss. Three downs fail the zone run.
- A failed zone run returns to the hub with no Marks and no weapon drop. The
  hunter restarts that zone from the level and cards owned when entering it.
  Progress inside the failed zone is lost. No weapon is given before the zone
  boss, so a failed run never takes a weapon away. If in-zone weapon drops are
  added later, those drops are lost on a failed run.
- After the zone 4 clear the climb is complete. Any cleared zone can be
  replayed from the hub for Marks and drops. A replay pays no XP and no new
  card picks, so it cannot level up.
- Each zone is its own world with its own waves, enemy mix, boss, art and
  zone name. Zone 2 is not a scaled copy of zone 1. The progression code reads
  a zone table (id, name, stage scene, tier, shop price, speed cutoffs), so
  each zone plugs in its own stage. `ZoneCurve` still sets the per-zone
  health, damage, XP and essence multipliers.
- Zones 2 to 4 need their own waves, enemies, bosses and art before they can
  be played. That content is not in this pass. Until it lands, tests use
  placeholder zone data; zone 1 uses the current stage.

## Carry between zones

- The hunter level, XP and the cards picked carry through the hub into the
  next zone. They do not reset on zone clear. Level and XP are saved with the
  climb at the hub.
- 3 card picks per zone, one per level-up. 12 picks across 4 zones. Level cap
  is 13.
- XP thresholds are cumulative and listed per zone:

  | Zone | Levels | XP to reach each level |
  |---|---|---|
  | 1 | 2 to 4 | 60, 130, 205 |
  | 2 | 5 to 7 | 285, 379, 480 |
  | 3 | 8 to 10 | 588, 714, 849 |
  | 4 | 11 to 13 | 993, 1161, 1341 |

- The boss pays 0 XP. The current 500 XP kill reward and the rank XP bonus
  are removed, or zone 2 level-ups arrive too early. The boss still pays
  in-zone essence, Marks, rank and the drop. `HuntGrade.xp_bonus` goes unused.
- Cards have rank 1 and rank 2. A pick can offer an unowned card at rank 1, or
  an owned card at rank 1 that rises to rank 2. Nine cards × 2 ranks cover
  the 12 picks. Rank 2 values:

  | Card | Rank 1 | Rank 2 |
  |---|---|---|
  | Sharpened Edge | +12% attack damage | +24% attack damage |
  | Swift Soles | +12% movement speed | +24% movement speed |
  | Iron Skin | +20 max HP, restore 20 | +40 max HP, restore 40 |
  | Mana Shard | +30 max mana, restore 30 | +60 max mana, restore 60 |
  | Phantom Trail | 6 damage every 0.5 s for 2 s | 9 damage every 0.5 s for 2.5 s |
  | Double Blink | 2 Shadow Step charges | 3 Shadow Step charges |
  | Soul Siphon | Shadow Step restores 8 HP | Shadow Step restores 16 HP |
  | Lingering Shade | Clone taunts 5 s | Clone taunts 7 s |
  | Veiled Shade | Clone cooldown 5 s | Clone cooldown 3 s |

- Cards stay for the whole climb, zones 1 to 4. The hub does not clear cards.
- The hub shows the cards owned, the hunter level and the XP bar.

## Zone score and rank

- Each zone has a score and multipliers for certain actions. Style pays: low
  damage taken, use of skills, different attacks, and speed.
- The score gives a rank: S, A, B or C.
- The rank is a zone-wide tally shown on the zone clear screen as `ZONE`
  `RANK`. It shares its shape with the existing boss `HuntGrade`, which is
  shown as `BOSS RANK`. Marks use the zone rank. Drop tier odds and buff floor
  use the boss rank.

  | Part | 0 points | 1 point | 2 points | 3 points |
  |---|---|---|---|---|
  | Speed (zone time) | slow | ok | good | fast |
  | Clean (damage taken or downs) | high | one down | no downs | no downs, little damage |
  | Style (different moves and spells that landed) | 1 kind | 2 kinds | 3 kinds | 4 or more kinds |
  | Boss rank (existing `HuntGrade`) | C | B | A | S |

  Total 0 to 12: S at 10 or more, A at 7 or more, B at 4 or more, else C.
- Zone time runs from stage start to the boss death. Speed cutoffs are kept
  per zone in the zone table because each zone has its own length. Zone 1
  first pass: 90 s or less is 3 points, 150 s or less is 2, 240 s or less is
  1, slower is 0. Zones 2 to 4 get cutoffs after their stages are playable.
- Clean: two or more downs is 0, one down is 1, no downs is 2, and no downs
  with damage taken at 20% of max HP at zone start or less is 3.
- Style kinds: light, heavy, Shadow Step, Phantom Trail, Shadow Clone, when
  the move lands or casts. One kind is 0, two is 1, three is 2, four or more
  is 3.
- Cutoffs are tuned after test runs.
- The rank is a grade only. It does not change the score of later zones. A
  live combo meter is not in this pass.

## Marks (shop currency)

- Marks are the shop currency. The name "Marks" replaces the "coins"
  placeholder.
- Marks come from the zone clear and the rank:

  | Source | Marks |
  |---|---|
  | Zone clear base | 50 |
  | Rank S / A / B / C | +100 / +60 / +30 / +10 |
  | Failed run | 0 |

  Then multiply by the zone essence multiplier (1.0, 1.2, 1.45, 1.75) and
  round to a whole number. A zone 1 S clear pays 150 Marks.
- The player can own one copy of each weapon archetype (12 in all). When the
  boss drop pool holds only owned archetypes, the boss pays 25 Marks instead
  of a weapon.
- Marks are saved in `user://save.cfg`, next to the current records.

## Weapons

Each weapon has fixed base stats (one archetype) plus a random roll: small
random stat changes and 1 to 3 random buffs. Rolls never change the archetype.
Weapons are sidegrades. A new weapon trades one stat for another. The player
owns at most one copy of each archetype, whether it came from a drop or the
shop.

Each archetype has its own sprite and attack look. Two weapons of different
archetypes never look the same. This replaces the legacy rule that kept one
signature sprite and showed Slot 2 as an aura shift only. The hunter has no
fixed signature weapon.

### Weapon slots

- The hunter has two weapon slots: slot 1 and slot 2. Both hold weapons from
  the player's armory. There is no fixed signature weapon.
- The starting weapon is Twin Curved Daggers. It is always kept, has the base
  profile below and no roll, and is not one of the 12 archetypes. It starts
  in slot 1. It does not count as an owned archetype for the drop pool.
- The player puts owned weapons into the slots in the hub. One slot is the
  active slot. The active slot sets the stats, buffs, sprite and attack look
  used in the zone run.
- Only the active slot applies. The other slot gives no stats.
- An owned weapon is in one slot or the other, or in neither. Weapons are
  never lost once owned. A new weapon fills the first empty slot, slot 2 while
  slot 1 holds the starting weapon.
- The player changes slots and the active slot in the hub only. There is no
  in-combat swap in this pass.
- The player can move a weapon back to the armory, which empties its slot. The
  active slot cannot stay empty: emptying it makes the other filled slot
  active. If both slots become empty, the starting weapon fills slot 1 and
  becomes active. If both slots are full, a new weapon stays in the armory
  unequipped. A new climb starts with the starter in slot 1 and slot 1 active.

### Base profile

The current daggers are the baseline: light 12 damage at 0.32 s cooldown,
heavy 26 damage at 0.85 s cooldown, +5 mana on a light hit. Reach is the
current `Attack` reach. All values below are a first pass for tests.

### Tier list

Tier 1 drops in zone 1, tier 2 in zone 2, tier 3 in zone 3, tier 4 in zone 4.
Zone N can drop tiers 1 to N.

**Tier 1, zone 1, Worn Steel.** Shop price 40 Marks.

| Weapon | Light | Light cd | Heavy | Heavy cd | Mana/light hit | Trait |
|---|---|---|---|---|---|---|
| Shadow Kunai | 13 | 0.30 | 24 | 0.85 | +5 | Fast light, lighter heavy |
| Watchman's Hammer | 10 | 0.32 | 30 | 0.95 | +5 | Heavy reach +10% |
| Alley Knives | 11 | 0.30 | 25 | 0.85 | +8 | More mana back |

**Tier 2, zone 2, Ashen.** Shop price 80 Marks.

| Weapon | Light | Light cd | Heavy | Heavy cd | Mana/light hit | Trait |
|---|---|---|---|---|---|---|
| Cinder Axes | 14 | 0.34 | 28 | 0.95 | +5 | Hard light, slow swings |
| Smoke Needles | 11 | 0.24 | 22 | 0.85 | +5 | Fast light, reach -10% |
| Glaive of Embers | 12 | 0.32 | 29 | 0.90 | +5 | Heavy reach +10% |

**Tier 3, zone 3, Frost.** Shop price 140 Marks.

| Weapon | Light | Light cd | Heavy | Heavy cd | Mana/light hit | Trait |
|---|---|---|---|---|---|---|
| Frost Twins | 11 | 0.32 | 25 | 0.85 | +10 | Legacy Frost; big mana back |
| Glacial Maul | 9 | 0.36 | 34 | 1.05 | +5 | Hardest heavy, heavy reach +10% |
| Rime Fangs | 14 | 0.29 | 23 | 0.85 | +5 | Fast light |

**Tier 4, zone 4, Void.** Shop price 220 Marks.

| Weapon | Light | Light cd | Heavy | Heavy cd | Mana/light hit | Trait |
|---|---|---|---|---|---|---|
| Void Reapers | 16 | 0.35 | 30 | 0.95 | +5 | -15 max HP |
| Phase Edge | 13 | 0.26 | 28 | 0.90 | +5 | Light reach -10% |
| Nightfall Cleaver | 11 | 0.34 | 38 | 1.10 | +5 | Hardest heavy, heavy reach +10% |

### Legacy weapon names

Legacy `docs/WEAPONS.md` has 22 weapons. Three names replace new names in the
list above. The stats do not change, and no legacy mechanic is added:

- Shadow Kunai (was Street Fangs)
- Glaive of Embers (was Emberbrand)
- Phase Edge (was Eclipse Twinblades)

Twin Curved Daggers is the starting baseline weapon, always kept and not a
drop. Frost Twins comes from the legacy-polish notes and stays in tier 3.

The other 18 legacy weapons are held for later passes. None is thrown away.

- Benzu: Stone-Forged Gauntlets, Earth Maul, Gate Fist, Gatebreaker Rifle.
- Sereisa: Lightning Rapier, Storm Lance, Lightning Bow, Storm Bangle.
- Vesol: Gate Crystal Focus, Mana Staff, Gate Crystal Shard, Inferno Bolt.
- Later combat pass: Portal Dagger, Oni Katana, Crescent Blade, Shadow Dart,
  Portal Blaster, Void Bracer.

### Random stats

- Light damage, heavy damage, light cooldown and heavy cooldown each roll a
  random offset of ±4% (tier 1), ±6% (tier 2), ±8% (tier 3) or ±10% (tier 4)
  from the base value. Mana per light hit and traits do not roll.
- A roll is made once, when the weapon drops or is bought. It does not change.

### Random buffs

A rolled weapon gets 1 buff (tier 1), 1 to 2 (tier 2), 2 (tier 3) or 2 to 3
(tier 4). The same buff cannot appear twice on one weapon.

| Buff | Range | Effect |
|---|---|---|
| Keen | +4 to +10% | Light damage |
| Weighted | +5 to +12% | Heavy damage |
| Quick | -3 to -8% | Light cooldown |
| Driven | -3 to -8% | Heavy cooldown |
| Siphoning | +1 to +4 | Mana on a light hit |
| Long Reach | +5 to +12% | Light and heavy reach |
| Umbral | +4 to +10 | Shadow Step damage |
| Veiled | -0.3 to -0.8 s | Shadow Clone cooldown |
| Vital | +10 to +25 | Max health |

Level-up cards stack with buffs and traits. Roll applies first, then buffs,
then flat upgrade bonuses, then cards:

- Light and heavy damage = ((base × (1 + roll%) × (1 + Keen or Weighted%)) +
  BLADES flat bonus) × Sharpened Edge.
- Cooldown = base × (1 + roll%) × (1 + Quick or Driven%), floor 0.1 s.
- Reach = base × trait × (1 + Long Reach%).
- Mana per light hit = base + Siphoning. Shadow Step damage = 30 + Umbral.
- Clone cooldown = card value (9, 5 or 3 s) + Veiled, floor 1.0 s.
- Max HP = 100 + Iron Skin card + Vital buff + IRON SKIN upgrades + weapon
  trait (-15 for Void Reapers).
- Roll offset rounds to 0.1%. Gameplay uses full float values; display rounds
  damage to 0.1.

### Boss drop

- Each zone boss always drops one thing on the kill: a weapon, or Marks if
  the pool is complete. A failed run drops nothing.
- The roll is random, and the level fits the zone. Tier is limited to the
  zone, so a zone 1 boss cannot drop a zone 3 weapon.
- Boss rank sets the tier odds: 70% top tier and 30% lower tiers on S, 50/50
  on A, 30/70 on B, 15/85 on C. The lower tiers share their part evenly,
  before the step-down rule.
- Boss rank also pushes buff values up. The lowest roll of a buff range is
  0% of the range on C, 20% on B, 40% on A and 60% on S. An S drop rolls in
  the top 40% of every buff range.
- The roll picks only unowned archetypes. If the tier picked by the rank has
  none left, the roll steps down to the next lower tier with an unowned
  archetype. When the player owns every archetype in the pool, the boss drops
  25 Marks instead.
- The kill shows a drop card with the weapon sprite, name, tier, stats and
  buffs. The weapon goes to the hub armory and carries a NEW mark. The player
  keeps it. If a slot is empty, the weapon fills it.

### Shop

- The shop sells the weapon archetypes the player does not own, for Marks
  at the tier prices above. An owned archetype is not listed and cannot be
  bought again, so a shop buy is never a duplicate.
- The shop lists every unowned archetype, one rolled entry each. Each entry
  shows its rolled stats and buffs before the buy. Stock rolls once per hub
  visit. When all 12 are owned, the shop shows an empty state.
- Shop rolls have no rank, so their buff floor is 0% (full buff range).
- A bought weapon goes to the armory. The player keeps it, and the archetype
  leaves the shop list. If a slot is empty, the weapon fills it. Marks left
  over are kept.

### Armory (equipment view in the hub)

- The hub has an Armory screen. It shows the two weapon slots with their
  sprites and the active slot, and every weapon owned. Each archetype appears
  once, plus the starting weapon: the armory holds at most 13 weapons.
- A selected weapon shows its full card and sprite: name, tier, zone it came
  from, how it was gained (boss drop or shop), base stats, rolled stats,
  buffs and the stat difference against the weapon in the active slot (green
  for better, red for worse).
- The player moves owned weapons into slot 1 or slot 2 and sets the active
  slot in the hub only. The active slot is the one used in the next zone run.
  The player cannot put the same weapon in both slots.
- The armory card shows the weapon sprite from its archetype sprite path. A
  placeholder sprite stands in until per-archetype art exists.
- Weapons in the armory are saved in `user://save.cfg`: archetype id, rolled
  stats, buff ids and values, source, origin zone, slot 1, slot 2 and the
  active slot. The starting weapon is always present and is not saved as an
  archetype. Level, XP, cards with ranks, Marks, cleared zones, the unlocked
  zone and the climb-complete flag are saved with the climb too.
- The game saves on every hub entry and after every hub change. There is no
  mid-zone save: quitting in a zone returns to the last hub save. A new climb
  resets progression and keeps settings.

## Hub flow

1. The hub opens after a zone clear or a failed run.
2. The hub shows the hunter level, XP bar, Marks, owned cards, the two skills
   (Shadow Step, and Shadow Clone from level 3) and the zone list.
3. The hub has two swap screens: Armory (put owned weapons in slot 1 and slot
   2 and pick the active slot) and Shop (buy unowned weapons with Marks). Skill
   swapping is not in this pass; the hub only shows the skills.
4. The player picks a zone. Zone 1 opens first; each cleared zone opens the
   next one. Cleared zones can be replayed.
5. Entering a zone starts a fresh in-zone run with the carried level, cards
   and the weapon in the active slot.
