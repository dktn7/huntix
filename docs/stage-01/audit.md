# Stage 01 audit: movement, environment and zone loop

Date: 16 December 2026.
Branch: `dev` (boss pass on top of cards).
Reference: legacy `dktn7/huntix-legacy` at `.worktrees/legacy-ref` (read-only),
docs `MOVEMENT.md`, `CAMERA.md`, `WORLD3D.md`, `ZONES.md`,
`zones/CITY-BREACH.md`, `bosses/VRAEL.md`, `GAMELOOP.md`, `WAVEMANAGER.md`, `BOSSES.md`,
`ENEMIES.md`, and the legacy gameplay sources
`EnemySpawner.js`, `BossEncounter.js`, `ZoneManager.js`.

This pass built the missing zone loop (3 waves -> VRAEL -> zone clear), ran
all headless suites, ran three bot playtests, captured and viewed real frames,
and compared movement and environment against the legacy docs. No file in
`art/` or `hunter.gdshader` was touched.

## 1. Current status

- Zone loop works end to end in the real scene: 11 wave enemies -> 1.2 s
  gap -> VRAEL (600 HP, two phases) -> `ZONE CLEAR`, 12 kills. The boss base
  drop is 200 essence / 500 XP plus a rank bonus (S to C) from clear speed,
  moves that hit and downs; zone 1 to 4 scaling is in `progression.md`. Base
  rank A clear: 435 essence.
- 18 suites pass, 0 failures, 0 script errors: `boss` 59, `stage` 51,
  `stats` 51, `audio` 69, `cards` 103, `magic` 95, `upgrades` 70,
  `health` 43, `depth` 44, and 9 more (route, facing, attack, enemy,
  enemy_ai, game_flow, pause, title, settings). `route` exit 0.
- Bot playtests: `aggressive` ZONE CLEAR 61.9 s, 12/12 kills, 2/3 downs;
  `cautious` ZONE CLEAR 71.4 s, 12/12 kills, 2/3 downs; `masher` STAGE FAILED
  63.6 s, 0 kills, 3/3 downs.
- Four boss frames were captured and viewed (`docs/stage-01/boss-*.png`):
  banner, Flame Charge telegraph, phase 2 pools, `ZONE CLEAR` splash.
- Presentation now draws Dabik from the animation kit (`base/` sheets and
  signal-driven clips; see `animation.md`). Movement rules in section 2 are
  unchanged: Blink still has no i-frames, attacks and spells still move at full
  speed, and air attacks and spells are still allowed.
- Not checked: human players, physical keyboard/gamepad, real audio output,
  fullscreen on real hardware, export, `tests/cloud.sh` (needs
  `/workspace/huntix-tools`, which is missing). Bots are scripts, not people.

## 2. Movement issues vs legacy `MOVEMENT.md` / `CAMERA.md`

Ordered by gameplay impact.

| # | Severity | Issue | Current (`dabik.gd`, `city_breach.tscn`) | Legacy docs |
|---|---|---|---|---|
| M1 | High | Shift Blink has no invulnerability frames | `blink_time = 0.14`, velocity `direction * 23`; `Health` still takes damage during it | Dodge has i-frames on frames 5-14 (167 ms) and is meant to dodge through attacks |
| M2 | High | No movement penalty while attacking or casting | Full speed while `attack.light()`/`heavy()` and while `Magic` casts; only Blink overrides velocity | Light attack 0x wind-up/active, 0.5x recovery; heavy 0x through recovery; spells 0.5x; HURT/KNOCKDOWN rooted |
| M3 | Medium | Blink distance, time and cooldown differ | 0.14 s x 23 = 3.22 m; cooldown 0.85 s from the press (about 0.71 s after it ends) | 3.5 m, 300 ms, cooldown 0.8 s after the dodge completes |
| M4 | Medium | Jump is lower and slower | `velocity.y = 9`, gravity 24: apex about 1.69 m at 0.375 s, air time about 0.75 s | Apex 2.5 world units, 0.5 s total (0.25 rise, 0.25 fall). Fire pools still clear because the pool check only needs `y > 0.7` |
| M5 | Medium | Air attacks and air spells are allowed | `dabik.gd` calls `attack.light()/heavy()` without a grounded check; `Magic._cast_step` has no airborne check; only Blink checks `is_on_floor()` | No attacks, spells or dodge while airborne; jump is evasive only |
| M6 | Medium | Arena is narrower than the legacy 40 units | `LIMIT.x = 15.5` -> 31 playable width; depth `LIMIT.y = 4.1` -> 8.2 units | Arena width 40 world units (hub 60) |
| M7 | Medium | Depth edges are hard stops, not soft push | Both x and z are `clampf` hard limits every frame | Hard walls at X edges, soft push at Y (depth) edges |
| M8 | Low | Speed and acceleration differ | `SPEED = 7.5`, `move_toward(..., dt * 65)` -> reaches top speed in about 0.115 s; no separate deceleration; direction changes ramp over a few frames | Dabik 7.0 units/s, acceleration 40 units/s² (about 0.18 s), deceleration 60 units/s², direction changes instant |
| M9 | Low | Camera framing and tilt differ from `CAMERA.md` | Orthographic `size = 8.6`, tilt `-24°`; follows player x, clamped to about +/-10.2, and lifts a little on jump (`p.y * 0.32`). Visible area about 15.3 x 8.6 units at 1280x720 | Ortho, vertical view 10, horizontal 17.8 (16:9), tilt 10-12° (11° default); clamped follow allowed for zone camera |
| M10 | Low | Blink cooldown starts at the press, not after the move; no dodge-specific sound beyond the existing blink behavior | `cooldown = RECHARGE` on press | 0.8 s after dodge completes |

Related controls that differ from the legacy hunter kit but are existing
design choices in this build: Shadow Step (E) and Shadow Clone are extra
spells; Blink is bound to Shift, Jump to Space. There is no sprint (matches
legacy). Landing has no lag (matches legacy). Camera is orthographic (matches
legacy), not perspective.

Suggested first fixes, if wanted: give Blink an i-frame window (for example
invulnerability for frames 4-11 of the 0.14 s blink) and block air attacks or
spells; tune jump to legacy height/time; widen playfield or document the
31-unit lane as the Stage 01 arena.

## 3. Environment issues vs legacy `WORLD3D.md` / `zones/CITY-BREACH.md`

Ordered by impact on the City Breach brief.

| # | Severity | Issue | Current (`city.gd`, `city_breach.tscn`) | Legacy City Breach brief |
|---|---|---|---|---|
| E1 | High | No portal entry or exit | No portal geometry anywhere in the scene; the run starts on the title screen and ends on the result panel; R restarts the same lane | Zone flow: portal entry through a facility entrance frame (green access light), exit portal opens on the left after VRAEL; no portal mesh in current scene |
| E2 | High | Story set pieces are missing | Scene has road, lane markings, broken parapets, 4 lamps, overhead cables, rubble, crates, skyline billboard, embers, hit/landing particles only | Facility entrance door frame with green access panel, containment cylinders and lab equipment in the lane, ID badge in debris, fire suppression vapour on the eastern wall, two partial signage frames ("-EARCH FA-" and blank) |
| E3 | Medium | Ground does not show the breached city | Asphalt `art/road.jpg` road with faded lane dashes and parapet edges; no fissures | Cracked concrete with glowing orange-amber gate energy fissures under the floor |
| E4 | Medium | Lighting is one-note warm orange | 4 warm orange `OmniLight3D` lamps spread across x (-15, -6, 6, 13), cool ambient `abbef3` at 0.65, orange skyline | Warm orange dominates the right side (gate source), cold blue-white from dead facility lighting on the left; amber emergency lighting |
| E5 | Medium | No distinct boss arena or right-side facility interior | Same road and parapets for waves and boss; boss appears at `(11.2, 0, -0.6)` with a plain orange capsule; death just hides the capsule | Boss arena floor distinct from the zone floor; VRAEL emerges from the collapsed facility interior deep on the right; death is an inward gate-energy implosion |
| E6 | Medium | World is built from many individual boxes, not GLTF world meshes with baked AO | Roughly 300 separate `MeshInstance3D` boxes (about 55 rubble, 96 cable segments, parapets, lane marks, 24 crates, lamp parts) plus 4 dynamic lights; many are separate draw calls | GLTF per category, baked AO/diffuse, max 15,000 triangles and 8 world draw calls per zone, no dynamic shadow maps (early box stubs allowed in early phases) |
| E7 | Low | Ambient particle count is higher than the brief | 165 rising embers (box emitter), plus hit bursts (20) and dust puffs (6-18) per event | Embers constant, slow, max 30 sprites |
| E8 | Low | Essence is banked directly, there is no essence magnet | Boss reward and kill essence go straight to the wallet (`Essence.add`) | VRAEL defeated -> essence magnet pickup before the exit opens; rewards are the same values, only the pickup flow is skipped |
| E9 | Low | ZONE CLEAR splash uses the standard result panel, no exit sequence | `ZONE CLEAR / VRAEL DEFEATED` splash then result panel; no walk-to-exit or hub | Exit portal opens; returning to hub is outside this single-stage build (README marks the full portal loop as future work) |

What already matches the brief: ruined city skyline with orange smoke/gate
glow (`art/city-breach-bg.webp`), broken parapets, scattered rubble, rising
embers, warm orange tone, lane markings, and no hazards during waves (fire
pools only appear in VRAEL phase 2).

## 4. Boss and zone-loop gaps

| # | Severity | Finding |
|---|---|---|
| B1 | Medium | VRAEL is a placeholder capsule with no sprite, no aura art, no death implosion. Sprites were off-limits for this pass. |
| B2 | Medium | Flame Charge leaves no fire trail; `VRAEL.md` describes a trail in phase 1 and a wider trail in Flame Charge+. |
| B3 | Medium | Fire Pools last 5 s and deal 8 per 0.6 s (up to about 64 over 5 s). Legacy doc says 8 s; legacy ZoneManager config lists 34 damage per pool hit. |
| B4 | Medium | Swipe checks distance only (2.3 m), so it also hits behind the boss; the brief says a 180-degree front arc. |
| B5 | Medium | Bots do not jump pools or dodge; both focused bots clear with 2/3 downs (boss hits 9 and 16). Human difficulty is unverified and may be harsh at 44/36/52 damage plus pool ticks on 100 player HP. |
| B6 | Low | Boss attacks alternate on a timer (Phase 1: 0.9 s idle, Phase 2: 0.7 s idle) rather than legacy per-attack cooldowns (7 s / 4 s / 10 s / 6 s). |
| B7 | Low | Phase change is a 0.55 s freeze + white flare, not the legacy brief slow-motion. |
| B8 | Low | No BURN status in this build, so the legacy burn synergy hint and VRAEL burn immunity do not exist. |
| B9 | Low | Boss reuses generic wave / wind-up / swing / bolt sounds; no VRAEL-specific audio or boss music phase change. |
| B10 | Low | Boss XP (500) lands after the level cap (level 3 at 160 XP), so it does not grant a card; it only fills the top-level bar. |
| B11 | Low | Upgrades cap at level 3; bots end every clear with 215 unspent essence and limited sinks. |

## 5. Enemy and wave differences vs `zones/CITY-BREACH.md`

Wave composition matches (4 grunts; 3 grunts + ranged; 2 grunts + bruiser;
boss). Differences found in the current enemy data:

| Enemy | Current | City Breach doc |
|---|---|---|
| Grunt | 80 HP, 0.4 s wind-up, 1.5 s light cooldown, 10 essence | 80 HP, 400 ms wind-up, 1.8 s cooldown, 5-20 essence |
| Ranged ("Torch") | 60 HP, 3.0 s fire cooldown, bolt with no ground patch | 60 HP, 2.5 s cooldown, fire lob leaves a 1 s fire patch on landing |
| Bruiser ("Slag") | 200 HP, 0.8 s wind-up, 3.0 s light cooldown, 3-hit stagger (implemented) | 250 HP, 800 ms wind-up, 3 s cooldown; also a no-damage Shove after 2 s proximity, which is missing |

The bruiser 3-hit stagger and ranged retreat behavior exist
(`enemy.gd`: `stagger_hits`, `State.RETREAT`).

## 6. General gameplay and build observations

- Cards exist only for level 2 and level 3; level cap is 3. A clear run
  reaches level 3 before the boss, so the boss XP reward has no card effect.
- The boss does not use the enemy director, so it can attack at the same time
  as no other enemies (it spawns alone). Shadow Clone does not taunt it
  (deliberate: boss always targets the player).
- Skill/spell target helpers now share `Stage.live_targets()` so Shadow Step,
  Phantom Trail and bots all include the boss. Shadow Step on the boss lands
  behind it and respects the lane clamp.
- Save records now see 12 kills for a clear; old saves with 11 are fine
  because they are only compared as a "most kills" value.
- `README.md` still lists the full portal loop, other hunters and co-op as
  future work; this pass keeps that scope.
- Audio has no new files; the boss entrance uses the existing wave sound.
- `tests/cloud.sh` was not run: `/workspace/huntix-tools` is not present in
  this environment.

## 7. Recommended order of follow-up work

1. Movement feel: add Blink i-frames (M1) and attack/cast movement rules
   (M2), then retune bot playtests. Add air attack/spell block (M5).
2. Jump values (M4) and arena width / depth-edge soft push (M6, M7) with
   updated movement tests; decide whether Stage 01 stays 31 units wide.
3. Boss readability and fairness: Swipe front arc (B4), fire trail (B2),
   pool duration/damage (B3), and consider lower boss damage or longer
   telegraphs if human play shows two+ downs per run (B5).
4. Environment art pass within the art rules: portal frame and exit (E1),
   facility props and signage (E2), ground fissures (E3), left/right split
   lighting (E4), distinct boss floor (E5), consolidate world meshes (E6).
5. Small data fixes: ranged fire patch, bruiser Shove, cooldown/HP table
   (section 5); give boss XP a use or raise the level cap (B10).
