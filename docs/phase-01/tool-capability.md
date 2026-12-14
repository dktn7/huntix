# Phase 01, Step 2: tool capability assessment

Checked on the machine that holds the checkout, 14 December 2026. Nothing below is assumed.

## Measured on this machine

| Tool | Present | What it can do here |
|---|---|---|
| Godot 4.8.stable.official.6b1d9928d | Yes | `Image` can load, crop, key, resize with Lanczos, composite and save PNG with alpha. All Phase 01 outputs were made with it. |
| ffmpeg 9.0.2 with libfreetype | Yes | Crop, scale, overlay, draw text, build labelled sheets, encode video. Needs Windows paths. |
| Python 3.14 | Yes, no `pip` | Runs scripts, has no image library. `pip` is not installed and `sudo` is not available. |
| Pillow, numpy | No | Cannot be installed without `pip` or root. |
| ImageMagick | No | - |
| Blender | No | Not installed, and no root to install it. |
| Aseprite | No | Not installed. No layered or indexed sprite editing. |
| Git and GitHub CLI | Yes | `gh` is logged in as `dktn7`. |
| Network | Yes | `pip`, Blender and Aseprite could be downloaded, but Pillow and Blender need an install step this account cannot run. |

## Image generation

The image tool available in this session makes one picture of about 1 megapixel and returns a JPEG. It can also edit a picture, but only from a public `https` link.

| Need | Status |
|---|---|
| Reference-guided generation from our own art | **Blocked.** The repository is private, so the tool cannot fetch `art/dabik.png`. The art would have to be published or hosted to use it as a reference. |
| Text-only generation | Possible, but the tool cannot see Dabik. The result would drift from his face, hair, coat and plates. The brief forbids a generic replacement, so this is not a safe route. |
| Transparent sprite output | **Not possible.** The tool returns JPEG with no alpha. A green or flat backdrop would need keying afterwards. |
| Exact frame size and boot anchor | **Not controllable.** Output is about 1 MP and not grid aligned. |
| Repeatable identity across five poses | **Not possible** without a reference image. Each pose would be a new interpretation. |

## 3D route

Blender is not installed. A portable copy could be downloaded, but a rigged, textured Dabik model does not exist, and building one is a modelling and texturing project, not a step in this phase. Rendering 3D to 2D also needs the model first, so it does not remove the blocker.

## What the tools do support well

- Measuring the original art: heights, boot lines, widths, palette. Done, see `asset-audit.md`.
- Keying the green-screen legacy sheets and removing the key fringe. Done, see `pose-03-side.png`.
- Uniform scaling to one canvas and exact boot anchoring. Done for all five slots.
- Labelled comparison sheets and in-game previews. Done, see `directional-poses.png` and `pose-preview-gameplay.png`.
- Checking that a pose sits on the road at the game's real size and shadow. Done.

## Update: the repository became public

With the repository public, the image tool could read `docs/phase-01/refs/identity-ref.png` directly through a raw link. Reference-guided generation then worked. Two rear three-quarter proposals came back, both keyed and on the game canvas with `tools/key_generated.gd`. See `proposals/` and `rear-3q-proposal.png`.

Limits that remain: the output is a JPEG or PNG of about 1 megapixel with no alpha, so the backdrop must be keyed. The frame size and boot line are not controlled by the tool; the key tool puts them right afterwards. Identity holds well but not exactly: hair, coat length, boots and body width still drift a little between attempts.

## Conclusion

This machine can audit, key, normalise, document and preview original art at a professional standard. It cannot draw new original frames of Dabik. The rear three-quarter view and an unarmed idle pose need one of these:

1. A public reference link or a temporarily public repository, so generation can use the real Dabik as its reference. This is the fastest path, and the first result still needs your approval.
2. Hand art or a commissioned sprite pass, delivered as PNG with the canvas and boot line from the master reference.
3. A modelled Dabik in Blender, then rendered to 2D. Slower, but gives consistent angles once built.
