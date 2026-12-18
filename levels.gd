class_name Levels
extends Node

## Experience and hunter levels for one run. `Stage` adds the `xp_reward` of each
## killed enemy. Levels are per run and reset by `Stage` on start, stop and
## finish, like `Essence` and `Upgrades`.
##
## Stage 01 is short, so four levels cover it: level 2 at 60 XP, level 3 at
## 160 XP and level 4 at 205 XP (the full wave clear, before the boss).
## `Magic` listens to `leveled` to raise maximum mana and unlock Shadow Clone
## at level 3. The HUD shows the level, the XP bar and the level-up flash.

## The hunter reached a new level. `level` is the new level, 2, 3 or 4.
signal leveled(level: int)
## The XP or the level changed.
signal changed

## Highest level in this build.
const MAX_LEVEL := 4
## Cumulative XP needed for each level above 1. The 11 wave enemies pay 205 XP,
## so level 4 arrives on the last wave kill, before the boss.
const XP_TO_REACH := {2: 60, 3: 160, 4: 205}

## XP earned in this run.
var xp: int = 0
## Current level, 1-based. Starts at 1.
var level: int = 1


## Sets XP and level back to the start. `Stage` calls it when a run starts or stops.
func reset() -> void:
	xp = 0
	level = 1
	changed.emit()


## Adds XP. Emits `leveled` once per level reached and returns the number gained.
func add_xp(value: int) -> int:
	if value <= 0:
		return 0
	xp += value
	var gained := 0
	while level < MAX_LEVEL and xp >= threshold_for(level + 1):
		level += 1
		gained += 1
		leveled.emit(level)
	changed.emit()
	return gained


## Cumulative XP needed for `target` level. Returns 0 for level 1.
func threshold_for(target: int) -> int:
	if target <= 1:
		return 0
	return int(XP_TO_REACH.get(target, 0))


## Cumulative XP needed for the next level, or -1 at the top level.
func next_threshold() -> int:
	if level >= MAX_LEVEL:
		return -1
	return threshold_for(level + 1)


## True when the hunter is at the top level.
func is_max() -> bool:
	return level >= MAX_LEVEL


## Progress from the current level to the next one, 0 to 1. Full at the top level.
func progress() -> float:
	if is_max():
		return 1.0
	var previous := threshold_for(level)
	var next := threshold_for(level + 1)
	if next <= previous:
		return 1.0
	return clampf(float(xp - previous) / float(next - previous), 0.0, 1.0)
