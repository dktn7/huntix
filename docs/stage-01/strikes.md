# Dabik • Eight-direction melee

[Godot close-up](strikes.gif) · [All 16 contact poses](strike-contacts.jpg) · [Full transparent atlas](../../base/strikes.png) · [Glove coordinates](../../tools/dabik/strikes/grips.json)

The camera looks down the same street for each pair of strikes. Start by looking away from the camera, then turn clockwise. Each pair opens with a short reach and finishes with a heavier downward cut. The capture is a scripted 20 fps close-up with no enemy. The base hands are empty.

![Eight directions in City Breach](strikes.gif)

## Gameplay

Hold a direction and tap J for light or K for heavy. A diagonal on the stick or keyboard selects a distinct three-quarter drawing. The nearest 45° view is chosen once from the direction passed by Attack.swung. Damage keeps its continuous heading. You can reverse or blink out without changing the direction of an existing hit.

| Attack | First extended pose | Moving release | Stationary clip including guard | Existing cooldown |
|---|---:|---:|---:|---:|
| Light | 33 ms | 150 ms | 500 ms | 320 ms |
| Heavy | 50 ms, low finish at 100 ms | 250 ms | 880 ms | 850 ms |

Damage still happens immediately. The next legal attack can replace the held guard. Blinking takes visual priority. Jump attacks reuse the ground attack drawings during the strike and return to the jump animation at the moving release time, even if the stick is neutral.

## Weapon and particle integration

The only new runtime texture is [base/strikes.png](../../base/strikes.png). Keep the legacy atlas for hurt, collapse and revival. Use the rendered Hunter sprite's frame and flip_h while its texture is STRIKE_SHEET. The actor may already be steering away from the original hit.

* The atlas has eight columns of 320 × 384 pixels. Each cell has its foot origin at (160, 374). Rows 0–4 show front, front right, rear right, rear and right. Mirror rows 1, 2 and 4 for left.
* Columns 0–7 show guard, extension, full reach, retraction, overhead, descent, low finish and rise. The current animation order lives in [DabikAnim](../../dabik_anim.gd).
* [grips.json](../../tools/dabik/strikes/grips.json) gives approximate visible glove centres in each unflipped cell, measured from top left in pixels. Index by sprite.frame. Subtract (160, 374), invert Y for up, negate X when flipped and multiply by sprite.pixel_size. A null point means that glove is obscured. Do not attach to the origin in that case.
* These are offline placement references. They do not define blade angles, draw order, equipment or particle behaviour. The source folder is excluded from exports. Copy any data needed at runtime into the equipment agent's resource. Check grip alignment with each equipped model, particularly where the rear arm disappears behind the torso.
* The pre-existing swing trail still uses Attack.swung. No new trail emitter or damage callback was added.

## Rebuild and review

The [source drawings](../../tools/dabik/strikes) were generated from the front and back in-game idle poses. Preserve the two four-by-four passes and the separate four-by-two profile sheet. Keep green margins around every figure and adjust glove coordinates if the hands move. The baker checks cropping and the glove pixels, keeps scale uniform within each view and anchors the lowest sole.

Run with the pinned Godot build from the project root.

```sh
godot --headless --script tools/bake_strikes.gd
godot --headless --import
godot --headless --fixed-fps 60 --script tests/strikes.gd
godot --headless --fixed-fps 60 --script tests/animation.gd
```

The directional test sets facing directly, shortens the wait between pairs by clearing cooldown after recovery, then simulates movement reversal, blink and a rear-left jump attack. It checks both contact poses, shader sampling, guard and recovery. The separate animation test follows attacks through spells, hurt, collapse and respawn.
