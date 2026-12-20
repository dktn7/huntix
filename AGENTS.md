# Huntix agent guide

These instructions apply to everyone working in `dktn7/huntix`, including Codex and Freebuff.

## Start safely

- Check `git status -sb`, fetch the latest remote branches and read the relevant README, scenes and tests. Preserve uncommitted changes. Use a separate worktree when sharing a checkout with another agent.
- Work on one task per branch. Never overwrite another agent's work, force-push shared history or merge without explicit owner approval.
- Treat `dktn7/huntix-legacy` as read-only reference. Never commit credentials, weaken TLS verification or bypass access controls.

## Branches and review

- Keep `main` for stable, owner-approved builds. Integrate through pull requests to `dev` after relevant automated tests pass.
- Start `feat/<topic>` and `fix/<topic>` from current `origin/dev`. If the task depends on an open feature, branch from that feature and target it in the PR. Record the dependency and recheck the base after integration.
- While Stage 01 is pending, start directional work from `origin/feat/stage-01` on `feat/directional-movement`. Once Stage 01 lands in dev, use dev.
- Cut `release/<version>` from dev when a milestone enters testing. Limit changes to fixes, optimisation and release preparation. Propose the tested release for main and carry fixes back to dev. Tag the approved main commit as `v<version>` with owner authorisation.
- For urgent production fixes, branch `hotfix/<topic>` from main and propose the fix for main and dev.

## Building or reviewing a zone

Read the [Huntix world-building skill](.agents/skills/huntix-world-building/SKILL.md) and [zone guide](docs/zones/README.md) before any environment build, review or handoff. Agents without skill discovery should open the files directly. Update the zone record with evidence and unresolved work. Every zone requires collision, contact feedback and a rendered check at hunter scale.

## Shared development skill

Read [Huntix game technology](.agents/skills/huntix-game-tech/SKILL.md) before choosing or evaluating gameplay technology, animation, VFX, environment tools or dependencies. It is a reference, not permission to install anything. Keep following the branch and verification rules above.

## Particles and visual effects

Read [docs/systems/fx.md](docs/systems/fx.md) before building particles or VFX. Build effects with the shared `Fx` system (`fx.gd`, `fx_projectile.gd`) and the `Elements` table (`elements.gd`). Do not add another particle stack or a new dependency. Effects are presentation only: they never change health, movement, input or game state. One-shot effects free themselves; looping effects belong to their owner. Add a check in `tests/fx.gd` for every new option, shape or form, and run `tests/elements.gd` after touching the element table.

## Preserve the game

For every zone build follow the [world checklist](docs/world-building.md). Collision and contact feedback, hunter-scale entrances and a rendered walkthrough are mandatory. Update the remaining work and evidence before handoff.

Keep Huntix's characters, proportions, artwork, branding and lore intact. Identify temporary art and missing poses honestly. Never substitute new character designs. Seek owner approval for major creative changes and milestones. Handle routine playtesting autonomously.

For City Breach, inspect Dabik's existing facing logic and art before changing them. Check movement toward and away from the camera, lateral movement, diagonal transitions, idle facing and stick drift. Watch foot contact, scale, lighting, shadows and camera tracking during movement and jumps.

## Verify gameplay changes

Use GDScript and the exact Godot build in `.godot-version` with matching export templates. Check local tools before assuming cloud paths exist. In Huntix Cloud, run `source /workspace/huntix-tools/activate` first. From the Stage 01 project root run these checks, stopping on failure.

```bash
test "$(godot --version)" = "$(cat .godot-version)"
godot --headless --import
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
```

Launch the actual scene with `godot --path .`. In the prepared cloud environment run `tests/cloud.sh` for graphical and runtime checks. Follow the README for recording. Keep MCP, Godot QA and agent controls confined to development builds. Never export an instrumented copy.

Exercise keyboard and controller input, inspect rendered frames and runtime logs, fix defects and rerun the relevant checks. Headless tests cannot establish visual quality. Distinguish simulated input from physical hardware. Include the commit, engine version, reproduction steps, expected and observed results, evidence and any unverified checks in the PR.
