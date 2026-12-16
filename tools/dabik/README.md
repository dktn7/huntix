# Dabik animation handoff

Based on Huntix dev at **b29bd01**. The kit is isolated by .gdignore so the shared game continues to use its own player, combat, boss, progression, input and audio code.

[Watch weaponless combat](docs/dabik/legacy-polish/unarmed-combat.mp4) · [Watch the sparring demo](docs/dabik/legacy-polish/flow.mp4) · [Combat frames](docs/dabik/legacy-polish/flow.jpg) · [Weaponless sheets](docs/dabik/legacy-polish/base) · [Legacy catalogue](docs/dabik/legacy-polish/artwork.csv)

![Weaponless combat in City Breach](docs/dabik/legacy-polish/unarmed-combat.jpg)

![Weaponless movement](docs/dabik/legacy-polish/unarmed.jpg)

## Reproduce both demos

Use Node 22 or newer, npm, Bash, zip and the Godot build pinned in .godot-version on PATH. From the repository root run

```bash
cd tools/dabik/tools/illustrated
npm ci --ignore-scripts
npm run build
npm test
```

The scripts print temporary project paths. In Godot, open the first for weaponless movement and combat or the second for sparring. The same projects are packaged in tools/dabik/docs/dabik/legacy-polish as unarmed-godot.zip and playtest.zip. [Sparring controls and asset notes](tools/illustrated/legacy/README.md) apply only to this lab.

## Load the weaponless animations in another Godot project

Copy [the entire base directory](docs/dabik/legacy-polish/base) to an unused res://base/ in a test project. Assign res://base/unarmed.tres to the SpriteFrames property on an AnimatedSprite2D or AnimatedSprite3D. Select idle_quarter and play. The resource contains 22 named clips and needs only the seven PNGs in that folder.

The resource pads movement frames with AtlasTexture margins. All clips share a 512 × 448 logical canvas and a foot contact at (256,420). For a centered AnimatedSprite3D use a vertical offset of 196. For AnimatedSprite2D use -196. Mirror horizontally for the other side. Default playback rates are for inspection. In gameplay, drive runs by distance and jump phases by vertical speed and landing. The sparring and unarmed demos still use their own movement controllers.

## Art contract

| Sheet in base/ | Cell | Columns | Playback |
|---|---|---|---|
| idle.png | 320 × 384 | 8 | Front, quarter, back in row order |
| side.png | 320 × 384 | 6 | Run 0–11, jump and landing 12–23 |
| front.png, rear.png | 320 × 384 | 8 | One directional cycle per file |
| city.png | 320 × 384 | 8 | Jump 0–7, Blink 8–15, four per facing |
| guard.png | 512 × 448 | 4 | Breathing 0–7, blink 8, transition 9 |
| combat.png | 512 × 448 | 4 | Jab 0–4, cross 5–10, heavy 11–17, air strike 18–21, landing 22–23. Clips reuse recovery poses. |

Use foot origins (160,374) and (256,420) respectively. Each change of sheet must update the hunter shader sampler as well as the Sprite3D texture. The approved unarmed idle and reconstructed gloves are available for review. Belt sheaths remain. Close-up hands need cleanup. The weaponless set covers movement, guard and side-facing melee. The separate legacy sparring and spell sheets still include original equipment. Frost overlays are a visual prototype.

## Weaponless combat review

In the first demo use G to toggle side guard. Tap J for a jab, tap again during the jab for the cross, then again during the cross for the heavy finish. K starts the heavy directly. Space followed by J starts the air strike. Its last pose holds until ground contact triggers strike_land. Shift cancels a grounded strike into Blink. The combat inputs use keyboard keys. Ground strikes block new movement input while existing momentum decelerates.

The three grounded clips last 17, 19 and 33 physics ticks at 60 Hz. These are visual timings for review. This demo has no hit detection, damage or equipment switching. Attacks use mirrored side poses even after depth movement. The main game's combat rules and equipped City Breach idle are unchanged.

For artwork changes, edit the body masks and joint coordinates in [base_combat.js](tools/illustrated/legacy/base_combat.js) and the playback weights in [base_library.js](tools/illustrated/legacy/base_library.js). The builder checks each cell for a single connected silhouette and edge clipping. The Godot check exercises all 24 cells, opposing input, recovery, Blink interruption and landing. To replay the recording sequence, run `godot --fixed-fps 30 --script unarmed_reel.gd` inside the first temporary project after npm test.

## Integration notes for Freebuff and Capy

Use the root game as the authority for damage, cooldowns, levels and controls. The isolated duel scripts have a test opponent and independent balance. Copying the lab controller over the root dabik.gd would remove health, card and spell behaviour.

- Root Attack.swung and Attack.hit_landed occur in the same physics tick. A delayed animation contact needs an explicit timing decision. Avoid applying damage twice.
- Root Magic.spell_cast emits step or clone. Keep tap/hold E and the level-three unlock. The kit uses separate test keys.
- Check root Health damage, death and respawn before adding hurt overrides. Clear temporary poses on reset.
- The shared game already includes VRAEL and other agents' gameplay. For a clean review fetch feat/dabik-animation-kit and inspect only tools/dabik.
