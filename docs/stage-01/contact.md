# City Breach • Body contact

[Watch the scripted collision check](contact.gif)

Run into either service terminal, a passage pier or the rails beside the south Metro stairs. Dabik stops on a direct approach and slides on an angle. The centre of the stairs remains clear. Hold against a wall and the impact should settle instead of looping.

- **Scenery** gives a cool flash and a muted thud. The existing arena limits also give feedback when the gate is closed. Open passages, loose debris, ground markings and background props stay passable.
- **Enemies** use their existing body shapes. Running into one gives an amber contact mark and a short recoil on Dabik. Bumping causes no damage, stun or knockback. Combat still resolves through the attack system.
- **Freight** now projects one unit farther into the street. Blink stops at an intact stack. Face it and heavy attack to break it, then walk into the space it occupied. Broken pieces stay decorative. Starting a new run restores the solid stacks.

The contact component checks inward velocity against every side normal from the physics step, including contacts reported together with the floor. It ignores soft touches below 3 units per second. Feedback is limited to one cue every 280 ms. The illustration returns to its resting position in 160 ms. The effect reuses a small mesh and existing SFX without spawning particles.

Run the deterministic check from the project root after importing.

```sh
godot --headless --fixed-fps 60 --script tests/contact.gd
```

The preview jumps between setups. The grunt is held still to isolate contact from attack damage. The capture uses simulated input and the gameplay camera.
