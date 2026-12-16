extends SceneTree

# Checks that the Dabik animation kit clips play from the existing gameplay
# signals without changing the controller: idle/run/jump/blink move sheets,
# Attack.swung plays attack_light and attack_heavy, Magic.spell_cast plays step
# and clone on the skills sheet, Health.damaged plays hurt, health death plays
# collapse then the downed loop, and Respawn plays revive before idle returns.

const IDLE_SHEET = preload("res://base/idle.png")
const COMBAT_SHEET = preload("res://base/legacy.png")
const SKILL_SHEET = preload("res://base/skills.png")

var tick := 0
var phase := 0
var missed := 0
var actor


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	if tick == 0:
		current_scene.get_node("HUD/Title").begin()
		current_scene.get_node("Stage").stop()
	tick += 1
	match phase:
		0:
			if tick < 2:
				return false
			verify(DabikAnim.duration(&"attack_light") > 0.59 and DabikAnim.duration(&"attack_light") < 0.61, "light clip lasts 0.6 s from the kit timing")
			verify(absf(DabikAnim.duration(&"attack_heavy") - 1.0) < 0.002, "heavy clip lasts 1.0 s")
			verify(absf(DabikAnim.duration(&"step") - 0.4333) < 0.002, "Shadow Step clip lasts 0.43 s")
			verify(absf(DabikAnim.duration(&"clone") - 0.5) < 0.002, "Shadow Clone clip lasts 0.5 s")
			verify(DabikAnim.frame_at(&"attack_light", 0.0) == 0 and DabikAnim.frame_at(&"attack_light", 0.3) == 4 and DabikAnim.frame_at(&"attack_light", 0.7) == 7, "light clip plays cells 0 to 7 in order")
			verify(DabikAnim.frame_at(&"attack_heavy", 0.0) == 20 and DabikAnim.frame_at(&"attack_heavy", 1.0) == 21, "heavy clip starts at cell 20 and ends at 21")
			verify(DabikAnim.frame_at(&"downed", 0.0) == 47 and DabikAnim.frame_at(&"downed", 1.5) == 47, "downed loop wraps every 1.5 s")
			verify(DabikAnim.is_loop(&"downed") and not DabikAnim.is_loop(&"revive"), "only downed loops")
			verify(DabikAnim.sheet_of(&"step") == DabikAnim.SHEET_SKILLS and DabikAnim.sheet_of(&"hurt") == DabikAnim.SHEET_COMBAT, "clips select the skills and combat sheets")
			verify(actor.action_clip == &"" and actor.sprite.texture == IDLE_SHEET and actor.sprite.hframes == 8 and actor.sprite.vframes == 3, "Dabik starts on the weaponless idle sheet")
			verify(absf(actor.sprite.offset.y - 182.0) < 0.01, "idle sheet uses the 320 x 384 foot anchor")
			actor.attack.light()
			phase = 1
		1:
			if tick == 4:
				verify(actor.action_clip == &"attack_light", "Attack.swung starts the light clip")
				verify(actor.sprite.texture == COMBAT_SHEET and actor.sprite.hframes == 8 and actor.sprite.vframes == 9, "light clip uses the 8 x 9 combat sheet")
				verify(absf(actor.sprite.offset.y - 196.0) < 0.01, "combat sheet uses the 512 x 448 foot anchor")
				phase = 2
		2:
			if tick == 26:
				actor.attack.heavy()
			elif tick == 28:
				verify(actor.action_clip == &"attack_heavy", "Attack.swung starts the heavy clip")
				verify(actor.sprite.texture == COMBAT_SHEET, "heavy clip stays on the combat sheet")
				phase = 3
		3:
			if actor.action_clip == &"":
				verify(actor.sprite.texture == IDLE_SHEET, "the attack clip returns to the movement pose")
				actor.get_node("Magic").spell_cast.emit(Magic.STEP)
				phase = 4
		4:
			verify(actor.action_clip == &"step", "Magic.spell_cast step starts the step clip")
			verify(actor.sprite.texture == SKILL_SHEET and actor.sprite.hframes == 8 and actor.sprite.vframes == 6, "step clip uses the 8 x 6 skills sheet")
			verify(absf(actor.sprite.offset.y - 196.0) < 0.01, "skills sheet uses the 512 x 448 foot anchor")
			phase = 5
		5:
			if actor.action_clip == &"":
				verify(actor.sprite.texture == IDLE_SHEET, "the step clip returns to the movement pose")
				actor.get_node("Magic").spell_cast.emit(Magic.CLONE)
				phase = 6
		6:
			verify(actor.action_clip == &"clone" and actor.sprite.texture == SKILL_SHEET, "Magic.spell_cast clone starts the clone clip")
			phase = 7
		7:
			if actor.action_clip == &"":
				verify(actor.sprite.texture == IDLE_SHEET, "the clone clip returns to the movement pose")
				verify(actor.health.damage(5.0, null), "a hit lands on Dabik")
				phase = 8
		8:
			verify(actor.action_clip == &"hurt" and actor.sprite.texture == COMBAT_SHEET, "Health.damaged starts the hurt clip")
			phase = 9
		9:
			if actor.action_clip == &"":
				verify(actor.sprite.texture == IDLE_SHEET, "the hurt clip returns to the movement pose")
				actor.health.kill()
				phase = 10
		10:
			verify(not actor.alive and actor.action_clip == &"collapse" and actor.sprite.texture == COMBAT_SHEET, "death starts the collapse clip")
			phase = 11
		11:
			if actor.action_clip == &"downed":
				verify(not actor.alive, "the player stays down during the downed loop")
				verify(actor.sprite.texture == COMBAT_SHEET and actor.sprite.frame >= 47 and actor.sprite.frame <= 49, "downed loop draws the downed cells")
				phase = 12
		12:
			if actor.action_clip == &"revive":
				verify(actor.alive and actor.health.current_health == actor.health.max_health, "Respawn resets health before the revive clip")
				verify(actor.sprite.texture == COMBAT_SHEET, "revive plays on the combat sheet")
				phase = 13
		13:
			if actor.action_clip == &"":
				verify(actor.sprite.texture == IDLE_SHEET and actor.alive, "revive returns to the idle movement pose")
				verify(actor.attack.cooldown_left == 0.0 and actor.blink_time == 0.0, "reset_state clears temporary poses and cooldowns")
				quit(1 if missed else 0)
	if tick > 900:
		verify(false, "animation sequence timed out")
		quit(1)
	return false
