# Enemy AI

Branch `feat/enemy-ai`, cut from `dev`.
Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed.

The stage had one enemy: it walked at the player and swung. The legacy design
notes describe a different fight. `huntix-legacy/docs/ENEMIES.md` asks for an
attack token system, position slots around the player, a telegraphed wind-up
before every hit and three archetypes, and `WAVEMANAGER.md` gives the wave
compositions. This branch brings that behaviour into the Godot build.

## What was added and changed

| File | Status | Role |
|---|---|---|
| `enemy_director.gd` | new | Class `EnemyDirector`: attack tokens and position slots |
| `enemy.gd` | rewritten | Class `Enemy`: the state machine, telegraph, stagger, ranged fire |
| `bolt.gd`, `bolt.tscn` | new | Class `Bolt`: the projectile of the ranged enemy |
| `grunt.tscn`, `ranged.tscn` | new | Two archetype scenes |
| `brute.tscn` → `bruiser.tscn` | renamed, retuned | The melee tank |
| `stage.gd` | changed | Wave table of enemy kinds, one director per run |
| `city_breach.tscn` | changed | The `brute_scene` export and its resource are gone; the stage picks its scenes itself |
| `tests/enemy.gd` | rewritten | 18 checks on the melee enemy |
| `tests/enemy_ai.gd` | new | 26 checks on the director, the ranged enemy and the bruiser |
| `tests/stage.gd`, `tests/stats.gd`, `tests/audio.gd` | changed | Wave counts, kills and damage totals follow the new waves |
| `tools/playtest_bot.gd` | changed | Reports hits, kills and attacks by kind, and the most attackers at once |
| `tools/capture_enemies.gd` | new | Saves the roster and both wind-up glows |
| `docs/stage-01/enemy-roster.png`, `enemy-telegraph.png`, `enemy-armour-glow.png` | new | Real frames, viewed |
| `README.md` | changed | The stage paragraph and the new test |

`attack.gd`, `health.gd`, `respawn.gd`, `dabik.gd`, `hud.gd`, `title.gd`,
`audio.gd` and `essence.gd` were not changed.

## Rules

| Rule | Value |
|---|---|
| Attack tokens | 2 for one player, from the notes |
| Token hold | From the wind-up until the end of the recovery |
| Token grant | On release, the closest waiting enemy gets it; a bruiser queues behind the grunts |
| Slots | One ring per kind: 6 around the player for grunts, 4 diagonals for the bruiser, 2 flanks for the ranged enemy |
| Slot claim | The free slot closest to where the enemy stands; a held slot is kept while it stays free |
| Spacing | A melee enemy waits at its slot, outside its own reach, and only a token holder steps in to swing |
| Telegraph | Every attack, with a glow that ramps through the wind-up |
| Poise | After a stagger an enemy cannot be staggered again by light hits for 0.6 s, so a player who lands every swing cannot lock it out of the fight |
| Bruiser armour | Hits do not stagger it after the first 0.4 s of its 0.8 s wind-up, shown by a colour switch and a pop |
| Bruiser stagger | Three light hits inside 1.5 s; a heavy hit always staggers |
| Ranged retreat | One 0.3 s step, then a 1.2 s cooldown. A continuous retreat walked it off the street |
| Playfield | Enemies are kept on the street; knockback cannot push them off the deck |

## Archetypes

| Value | Grunt | Ranged | Bruiser |
|---|---|---|---|
| Health | 80 | 60 | 200 |
| Speed | 4.2 | 3.0 | 3.0 |
| Damage | 7 | 8 per bolt | 14 |
| Attack cooldown | 1.5 s | 3.0 s | 3.0 s |
| Wind-up | 0.4 s | 0.7 s | 0.8 s |
| Recovery | 0.3 s | 0.4 s | 0.6 s |
| Attack range | 1.5 | fires to 7.5 | 2.0 |
| Reach | 1.2 | — | 1.4 |
| Slot distance | 2.9 | 6.0 | 3.0 |
| Stagger | Any hit | Any hit | 3 light hits in 1.5 s, or a heavy hit |
| Poise | 0.6 s | 0.6 s | 0.6 s |
| Essence | 10 | 10 | 10 |

The ranged enemy fires from up to 7.5 units, keeps its distance, strafes a
player who stands still and backs away when the player closes inside 3 units.
Its range stays inside the camera frame (half-width 7.64 units at 16:9).

## `Enemy` state machine

`IDLE → AGGRO → [token] → TELEGRAPH → ATTACK → RECOVER → AGGRO`, with `WAIT`
while a token is refused, `RETREAT` for the ranged back-away step, `HURT` for a
stagger and `DEAD` for a kill. `HURT` interrupts the wind-up unless the enemy is
in an armoured or poise window. Signals: `state_changed`, `attacked`.

The enemy keeps the old contract: it needs `CollisionShape3D`, `Body` and
`Health`, `Attack` is optional, and `alive`, `direction`, `activate` and
`reset_state` are unchanged, so `Attack`, `Respawn` and the stage work as before.

## `EnemyDirector`

Values: `tokens_max`, `bounds`, `slot_position(enemy)`, `attackers()`,
`waiting()`, `has_token(enemy)`, `request_token(enemy)`, `release_token(enemy)`,
`register(enemy)`, `unregister(enemy)`, `tick(player)`, `clear()`. `register`
sets `enemy.director`, so an enemy spawned by the stage is in the formation
without a second call.

## Waves

| Wave | Enemies |
|---|---|
| 1 | 4 grunts |
| 2 | 3 grunts, 1 ranged |
| 3 | 2 grunts, 1 bruiser |

`Stage.WAVES` is now a table of kinds and `Stage.TOTAL` is 11, so the HUD and
the result panel follow without a change to `hud.gd`.

## The swing's hit box

A melee attack used to be a single sphere query fired on one frame, so the swing
existed for 16 ms and the arc on screen meant nothing. `enemy_attack.gd` turns it
into a hit box: the wind-up hands over to an ATTACK state that keeps the box live
for the window the archetype swings through, and the box sweeps the arc in front
of the body on every physics frame of it.

| Archetype | Arc | Window | Push |
|---|---|---|---|
| Grunt | 120° | 100 ms | 2.5 |
| Bruiser | 100° | 160 ms | 5.0 |
| Ranged | — (bolts) | — | — |
| VRAEL (swipe) | 110° | 60 ms | 2.5 |

The reach, hit height and damage stay in each scene's `Attack` numbers, which the
zone curve already scales; the component owns the shape and the timing. Three
rules fall out of that and are checked in `tests/enemy_combat.gd`:

- **One swing, one hit per body.** A body hit on an early frame of the window is
  not hit again on a later one.
- **The arc decides, not proximity.** A body behind the swinger is missed even
  inside reach, while two bodies inside the arc — the player and a decoy — take
  the same swing.
- **An interrupted swing stops hitting.** A stagger or a death goes through
  `stop()`, so the wind-up a player broke cannot land afterwards.

The box reaches only 0.4 units past the scene's reach so a body's own radius does
not make a visible hit miss. The arc, not extra reach, is what makes the swing
readable — with a longer reach the bots stopped clearing zone 1, and with the box
sweeping on the same frame the wind-up ended the cautious bot dropped from a
clear at 68.8 s with one down to 81.9 s with two. The swing therefore lands on
the first tick of the window. The boss is the exception: his fight is tuned around
the swipe landing on the frame the wind-up ends, so `boss.gd` sweeps once
immediately after opening the box.

## Move tables

Each archetype's attacks live in one table, `EnemyAttack.MOVES`, and a move owns
the shape of its hit box, how long it stays live, its knockback, what it
multiplies the scene's damage and reach by, and which sheet row plays. The scene
still owns the raw numbers, so the zone curve keeps scaling them.

| Kind | Move | Arc | Window | Wind-up | Damage | Push | Token |
|---|---|---|---|---|---|---|---|
| Grunt | swipe | 120° | 100 ms | x1.0 | x1.0 | 2.5 | yes |
| Bruiser | slam | 100° | 150 ms | x1.0 | x1.0 | 5.0 | yes |
| Bruiser | shove | 90° | 200 ms | x0.44 | 0 | 6.0 | no |
| Ranged | bolt | — | — | x1.0 | x1.0 | 1.5 | yes |
| VRAEL | swipe | 110° | 60 ms | x1.0 | x1.0 | 2.5 | — |

The bruiser's two attacks are the ones `ENEMIES.md` gives it. **Slam** is the
armoured overhead it already had. **Shove** is the positional answer: it fires
when the player has stood inside 1.5 units for 2 s, it needs no attack token, it
deals no damage, and it plays the `shove` row the sheet already carried. It is an
answer rather than a stance — the bruiser plants itself for that one attack and
goes back to its slot afterwards, because a bruiser that simply stood still
became a training dummy and the aggressive bot cleared eight seconds faster.

A shove cannot go through `Health.damage`: that refuses zero damage, and routing
it as chip damage would hand the player the 0.55 s of invulnerability a real hit
buys, which is the opposite of what a shove is for. `Health.shove()` moves the
body and makes it flinch with no damage and no invulnerability frames.

## Families, not more bodies

The same three bodies arrive as three families, which is how the roster grows
without another sheet for every enemy. `EnemyBreed` holds the table and `Stage`
hands the family out as a wave spawns.

| Family | Health | Damage | Wind-up | Recovery | Extra stagger | Reward |
|---|---|---|---|---|---|---|
| Standard | x1.0 | x1.0 | x1.0 | x1.0 | 0 | the body's own |
| Zone variant | x1.15 | x1.1 | x1.0 | x0.9 | — | the zone curve's |
| Corruption | x1.8 | x1.35 | x0.9 | x1.0 | +1 hit | x3 essence, x2 XP |

A zone variant also carries the zone's own rule and wash, so the same grunt reads
green and heavy in the Ruin Den, violet and quicker to recover in the Shadow Core,
and blue and faster in the Thunder Spire. The family rewrites the fields it names
on a move — a zone grunt swings a 150° arc, a corrupted one swings for 1.25x — and
never a field the table does not carry.

Zone 1 spawns the authored bodies and must keep doing so; its waves are the ones
the design notes set. From the Shadow Core one body a wave arrives corrupted, and
the Thunder Spire sends two.

A family only buys a tinted sheet. The silhouette, the telegraph and the token
rules stay what they were, so the player meets a body they already know and learns
the change from the fight.

## The husk: a body that denies ground

The three authored bodies each answer one thing — the grunt pressures, the ranged
unit holds distance, the bruiser punishes greed — and none of them denies ground.
The husk does: it is slow and thin (45 health, 2.1 m/s), it never swings, and it
bursts the road open where it stands. Killing it leaves a burning patch where it
fell. Standing still in a cleared corner stops being safe.

It is one move in the table (`burst`, the `pool_spawn` row, no damage of its own,
no attack token) and a `hazard_scene` on the scene, which is the same `FirePool`
VRAEL drops. `_leave_hazard()` runs both on the burst and on death, so the hazard
is a property of the body rather than of a particular attack.

It arrives with the zone that has ground to deny: `HUSKS_BY_ZONE` gives zone 1
none, so the authored waves are untouched, and adds one from the Ruin Den and two
from the Thunder Spire. Husks are appended to a wave rather than woven into it.

## The husk's art

The husk is drawn from the same lineage as the grunt — the gate soldier — but
burnt out: an empty suit of charred plate, no helmet and no face, only a cracked
shell with a dark gap lit from inside, and the belly torn open around coals that
still glow. It is drawn smaller and thinner than a grunt on purpose, so the first
thing a player reads at distance is that this one is a shell, not a soldier.

Six strips make the sheet, all of them redrawn (`STRIP_ONLY` in the sheet
builder, cell 224): idle, walk, telegraph, hurt, dead and pool_spawn. There is no
attack row because the husk never swings; its wind-up plays `telegraph` and the
burst itself plays `pool_spawn`. The burst row is the one that sells the trick —
the shell tearing open from inside with fire pouring out.

Two things about its tone are deliberate. It is graded to a higher brightness
than the other kinds (`KIND_LUMA`), because at the shared target charred plate
reads as a silhouette at the far end of the street. And the strips are keyed with
the panel pass in `tools/key_green.gd`: the generator painted a white slab behind
each figure instead of using the green screen, so the border colour is flooded out
from the edge inward, and the hurt and dead rows drop the pieces the generator
left floating in the air.

`tools/capture_husk.gd` shoots the roster beside a grunt, the wind-up, the burst
and the patch it leaves, into `docs/stage-01/husk-*.png`.

## A body per zone

Past zone 1 every body wears its zone's own sheet rather than a wash laid over the
sheet it was drawn with. `tools/zone_sheets.gd` derives them from the approved
art: the silhouettes, ink lines and cells are untouched, the plate takes the zone's
neutrals, and the ember cracks — the one colour every body carries — burn that
zone's gate energy instead.

- Ruin Den: the faint green seeping through its cracks, grey-green plate.
- Shadow Core: violet void with white-hot cores, plate pulled toward the dark.
- Thunder Spire: electric blue storm, plate pulled toward slate.

That is the palette of the zone notes, and it keeps the art cost flat: one sheet
per body and three recolours, not a second drawing of nine enemies. `Enemy` only
changes what it draws — `set_zone_look()` swaps the texture and rebuilds the same
manifest, so a body mid-row keeps its frame. `Stage` hands the look out where it
already hands out the numbers, and zone 1 is left alone because its waves are the
ones the design notes authored.

`tools/capture_zones.gd` photographs the four bodies in all four looks
(`docs/stage-01/zone-<n>-roster.png`) and `tests/zone_look.gd` holds it down.

## Looking alive

A body that notices the player and swings on the same frame reads as a machine.
Every enemy now takes a beat before it acts: a quarter second from seeing the
player, a third of that when it re-engages someone it already knows. It still
walks and turns during the beat, it just does not swing, and the beat is spent
facing the player so the turn is visible.

Each body also leans one way, rolled from where it spawned and which archetype it
is rather than from a random source, so a replay looks the same and the bot
playtests stay comparable:

| Temper | Reaction | Idle cadence |
|---|---|---|
| Aggressive | x0.7 | x1.4 |
| Steady | x1.0 | x1.0 |
| Cautious | x1.35 | x0.75 |

While a body has nothing to attack it gives itself something to do: a glance over
the shoulder, a shift of weight, a heavy breath out. The poses cycle rather than
repeat, each body starts at a different point in the cycle, and the sprite is
tilted into them so the movement is visible rather than implied.

Bodies announce what they are about to do through `barked(what)` — `spotted` and
`attacking` today. Nothing plays it yet: `audio.gd` belongs to another agent, so
the state machine only says it.

What this costs, measured on the three bots: aggressive clears zone 1 in 46.8 s
with one down (was 53.0 s with two), cautious in 88.4 s (was 68.8 s), and the
masher still fails at 73.7 s (was 67.2 s). A quarter second of hesitation helps
whoever is attacking first, which is why the aggressive run got faster and the
cautious one slower.

## Reading the fight

Two cues were missing from the notes and are in now.

**The swing's arc is drawn on the road through the wind-up.** The fan is built
from the move table — its width is the move's arc and its radius is the reach the
scene gives the body — so what a player sees during the telegraph is exactly the
box that will open. It fades in as the wind-up completes and disappears the frame
the swing lands.

**A waiting body is dimmed.** `ENEMIES.md` asks for the token-less enemy to read
as waiting rather than as the next thing to hit you, so a body in WAIT plays its
idle row at 72% brightness and returns to full colour the moment it is granted a
token.

## Difficulty by zone

The enemies stay as smart in zone 1 as anywhere else: the same tokens, slots,
telegraphs, steering and fallback rules apply in every zone. What rises zone by
zone is pressure on those behaviours, and it lives in `zone_curve.gd` next to the
health and damage multipliers it already carried:

| Zone | Walk speed | Wind-up | Gap between attacks | Attackers |
|---|---|---|---|---|
| 1 | x1.00 | x1.00 | x1.00 | 2 |
| 2 | x1.05 | x0.92 | x0.90 | 2 |
| 3 | x1.10 | x0.85 | x0.80 | 3 |
| 4 | x1.15 | x0.78 | x0.72 | 3 |

Two floors keep it honest. A wind-up never drops below 300 ms, the minimum the
enemy notes ask for on every attack, and the gap between two attacks never goes
under 0.35 s. Neither floor retunes an authored value: a zone that leaves a
number alone hands that number back untouched, so zone 1 fights exactly as the
scenes are authored. `_scale_enemy` in `stage.gd` applies the row on spawn and
the stage sets the token pool from it, so a wave in zone 3 asks for a third
attacker at once rather than giving any one enemy a shorter memory.

This is also the hook a wave-survival mode would use: the ramp is a pressure
value feeding the same curve, not a second AI.

## Deviations from the notes

- **Bruiser health.** The notes give 250. This branch uses 200 so the first
  pass does not turn the last wave into a single long grind; the bot runs below
  are the evidence, and the value is one line in `bruiser.tscn`.
- **Notice range.** The notes use 6 to 12 units. The street is 31 units wide and
  waves spawn at its ends, so every enemy notices at 34; otherwise a wave can
  spawn out of range and stand still.
- **Ranged slots.** Two flank slots, not four around the player: the street is
  long and shallow, and a slot at 6 units in depth falls outside it.
- **Essence.** All three archetypes pay 10, so the essence and upgrade suites
  and the tuned economy are unchanged. Per-kind rewards are a follow-up.
- **No boss.** VRAEL is not in this branch.

## Checks run

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/enemy.gd
godot --headless --fixed-fps 60 --script tests/enemy_ai.gd
godot --headless --fixed-fps 60 --script tests/stage.gd
godot --headless --fixed-fps 60 --script tests/stats.gd
godot --headless --fixed-fps 60 --script tests/attack.gd
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
godot --headless --fixed-fps 60 --script tests/depth.gd
godot --headless --fixed-fps 60 --script tests/game_flow.gd
godot --headless --fixed-fps 60 --script tests/title.gd
godot --headless --fixed-fps 60 --script tests/upgrades.gd
godot --headless --fixed-fps 60 --script tests/audio.gd
```

| Suite | Result |
|---|---|
| import | 0 errors |
| `tests/enemy.gd` | 18 pass, exit 0 |
| `tests/enemy_ai.gd` | 26 pass, exit 0 |
| `tests/stage.gd` | 43 pass, exit 0 |
| `tests/stats.gd` | 49 pass, exit 0 |
| `tests/attack.gd` | 22 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/route.gd` | exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |
| `tests/game_flow.gd` | 21 pass, exit 0 |
| `tests/title.gd` | 30 pass, exit 0 |
| `tests/upgrades.gd` | 70 pass, exit 0 |
| `tests/audio.gd` | 36 pass, exit 0 |

430 checks pass in total.

`tests/enemy_ai.gd` covers: at most two attackers at once, a waiting enemy, one
slot per enemy at the preferred distance, a token passed to a waiting enemy when
its holder dies, a hit that cancels a wind-up, the bruiser armour, the bruiser
stagger threshold, the ranged enemy keeping its distance, firing, backing away
and staying on the street, the bolt damage, four grunts staying on separate
slots at the street edge, and a bolt that still lands after its shooter dies.

## Playtests

```sh
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=aggressive
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=cautious
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=masher
```

| Profile | Result | Time | Kills | Downs | Hits taken | Most attackers at once |
|---|---|---|---|---|---|---|
| `aggressive` | STAGE CLEAR | 43.6 s | 11 / 11 | 1 / 3 | 20 | 2 |
| `cautious` | STAGE CLEAR | 46.6 s | 11 / 11 | 1 / 3 | 18 | 2 |
| `masher` | STAGE FAILED | 68.7 s | 0 / 11 | 3 / 3 | 45 | 2 |

The token cap shows in every run: never more than two enemies attacked at once.
The reports break hits taken and attacks fired down by kind, which is how the
archetypes were checked against each other. For reference, the same bots on
`dev` before this branch cleared in 51.3 s and 58.5 s with two downs each.

## What changed after the first review

The first playtest pass exposed three problems, all fixed here:

- **A ranged enemy kited itself off the deck** and out of reach, so wave 3 could
  never be finished. The retreat is now one bounded step and every enemy is
  clamped to the street.
- **Waiting enemies hugged the player**, because a slot at 1.25 units sits inside
  the player's 2.7-unit swing reach. Slots now sit outside reach (2.9 for a
  grunt) and only a token holder steps in.
- **A player who landed every swing locked enemies out** of the fight: each hit
  staggered, and the stagger is longer than nothing. Poise gives an enemy 0.6 s
  after a stagger in which light hits hurt but do not stagger.

Two review findings, both fixed here:

- **Mirrored slots could overlap.** Near a street edge an outward slot is mirrored
  inward, and two angles can land on the same point, so two grunts shared a
  destination. The director now reserves final points with a 0.9-unit gap rather
  than angle indices.
- **A bolt outlived its shooter.** If the ranged enemy died while a bolt was in
  the air, the bolt handed a freed node to `Health.damage` and the hit was lost.
  It now passes null and still lands.

## Frame capture

Rendered on the device GPU (Compatibility renderer, NVIDIA T600, 1280 x 720,
dummy audio):

```sh
godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_enemies.gd
```

`enemy-roster.png`, `enemy-telegraph.png` and `enemy-armour-glow.png` come from
that run. I looked at all three. The roster shows the three bodies and their
sizes; the telegraph frame shows a grunt glowing orange and the ranged enemy
charging blue; the armour frame shows the bruiser deep red in the armoured half
of its wind-up with a bolt in flight.

## Unverified

- The bodies carry the real legacy art since `feat/enemy-art`; see
  `docs/stage-01/enemy-art.md` for the sheet pipeline and what still needs an art
  pass.
- The captures are from a laptop GPU, not the AYN Thor.
- No physical gamepad.
- The bots are not people. Balance is tuned to them, not to human players.
- Two wind-ups can overlap; whether a player can tell which one to interrupt is
  a real-screen question.
- The waiting state has no visual cue (the notes ask for a dimmed enemy). There
  is no enemy audio either: `audio.gd` only listens to the player's attack.

## Follow-ups

- Enemy audio for the wind-up and the bolt.
- A waiting cue once enemy art exists.
- Per-kind essence rewards.
- VRAEL as the boss, and the other zones' wave tables.
