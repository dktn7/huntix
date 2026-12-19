# Rooms mock | four closed rooms, a door choice, a steeper camera

Status: **a mock, not a build.** It exists to answer one question before any of it
is committed to: does Huntix read better as a run of closed rooms — Hades-shaped —
or as the corridor it is now? Nothing in `city_breach`, the zones, the stage or the
enemy AI changed to make it; the mock is a driver script over the real Ruin Den.

```sh
godot --path . --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 --script tools/rooms_mock.gd
```

## What it changes, and only this

| Knob | Street build | Mock |
| --- | --- | --- |
| Playable depth | 8 to 18 units, depending on the chamber | **5.5 units**, fenced by stone |
| Camera pitch | 24° | **33°**, closer in (`size 8.4` instead of ~11) |
| Arena | one continuous lane through four chambers | **four closed rooms**, stone at both ends |
| Pacing | wave → walk east → wave → boss | **room → door choice → room** |
| Choice | none | two doors, one route taken, `ROOM CLEAR` card between rooms |

The geometry, props, enemies, fight and the hunter are the real ones. The hunter is
driven by a crude scripted brain (walk at the nearest body, swing in reach, blink
away from a bad read) purely so the rooms play while filming — it is not a playtest
bot and its numbers mean nothing.

## What to look at

1. **Does a step toward the camera read?** At 33° a body moving from lane edge to
   lane edge changes place on screen; at the street's 24° it barely does.
2. **Does 5.5 units of depth feel like a room or a corridor?** Three body widths is
   the classic depth-brawler budget (Streets of Rage, Dragon's Crown); the Ruin Den
   ships with up to 18.
3. **Does the door card make a run feel like a run?** Two doors and a name is the
   cheapest possible version of Hades' room choice — enough to tell whether the
   *structure* is what is missing, before building branching rooms.
4. **Does closing the room at both ends fix the swarm?** With the fight in a box
   the hunter cannot be chased down a lane, and bodies cannot slip past him.

## Honest limits of the mock

- Both doors lead to the same next room; the branching that makes Hades' choice
  matter is not there.
- The rooms are the same tunnel section re-dressed by position, not authored rooms.
- The door card is one `Control` drawing two rectangles; it is not a UI pass.
- A room that will not fall is cleared by script after 14 seconds so a film always
  reaches the doors — the Foundation Blocks in room 3 are the case that needs it.
- The HUD is the real one, so the zone's wave counter still reads `WAVE 1/3`
  beside the mock's `ROOM 1/4`; the wave banner is hidden, the counter is inside
  the overlay and was left alone rather than forking the HUD for a mock.
- Nothing is saved, nothing is balanced, and no number here is a tuning decision.

## What a real version would need, if this reads better

- **Rooms as data**: a room is a roster, a floor plan and a set of exits, so a zone
  authors four to six of them rather than one lane.
- **Exits with consequences**: a boon, an elite, a shortcut — otherwise the choice
  is decoration.
- **A draft that matters**: the existing level-up cards become the boon pool, with
  synergy tags borrowed from the element table.
- **A death loop**: what a run leaves behind when it ends, which the build has no
  version of yet.
- **Camera and depth as project settings**, not per-scene constants, so a zone can
  choose 33°/5.5 and City Breach can keep its street.
