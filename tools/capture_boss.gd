extends SceneTree

# Captures the zone boss loop: VRAEL entrance banner, phase 1 telegraph with
# the HUD boss bar, phase 2 fire pools, and the ZONE CLEAR splash.
# Run with a display: DISPLAY=:0 godot --path . --rendering-driver opengl3 --script tools/capture_boss.gd
var tick := 0
var boss_age := 0
var pool_age := -1
var clear_age := -1
var shot_telegraph := false
var dropped_to_phase_two := false
var shot_pools := false

var stage: Stage
var actor
var boss: Boss

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name, " ", image.get_size())

func pools() -> int:
	var count := 0
	for child in current_scene.get_children():
		if child is FirePool and is_instance_valid(child):
			count += 1
	return count

func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage")
	tick += 1
	var cards := current_scene.get_node_or_null("Stage/Cards") as Cards
	if cards and cards.is_open():
		cards.pick(0)
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
		stage.spawn_gap = 0.03
		stage.wave_gap = 0.05
		stage.boss_gap = 0.05
		stage.max_deaths = 99
		return false
	if stage.state == Stage.WON:
		clear_age += 1
		if clear_age == 20:
			shot("boss-clear")
		elif clear_age == 170:
			shot("boss-rank")
		elif clear_age == 176:
			print("DONE kills=", stage.kills, " essence=", stage.essence.amount, " rank=", stage.boss_grade)
			quit(0)
		return false
	if stage.boss == null:
		for enemy in stage.enemies.duplicate():
			enemy.health.kill()
		return false
	boss_age += 1
	if boss == null:
		boss = stage.boss
		actor.health.invulnerability_time = 99.0
		actor.health.heal(1000.0)
		actor.global_position = Vector3(5.0, 0.0, 0.4)
		actor.direction = Vector3.RIGHT
	if boss_age == 24:
		shot("boss-banner")
	if boss.state == Boss.State.TELEGRAPH and boss.attack_name == &"flame-charge" and not shot_telegraph:
		if boss_age > 150 and boss._timer < 0.65:
			shot("boss-telegraph")
			shot_telegraph = true
	if shot_telegraph and not dropped_to_phase_two and boss.state == Boss.State.RECOVER:
		boss.health.damage(250.0, actor)
		dropped_to_phase_two = true
	if boss.phase == 2 and pools() >= 3:
		if pool_age < 0:
			pool_age = 0
		pool_age += 1
		if pool_age == 50 and not shot_pools:
			shot("boss-pools")
			shot_pools = true
		if pool_age == 60:
			boss.health.kill()
	return false
