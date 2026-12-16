extends SceneTree
var t := 0
var failed := false

func _initialize():
	change_scene_to_file("res://legacy/duel.tscn")
func check(value,what):
	print("PASS " if value else "FAIL ",what)
	failed = failed or not value
func key(a,k):
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	a._input(e)
func pad(a,b):
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = true
	a._input(e)
func _physics_process(_dt):
	if not current_scene: return false
	var a = current_scene.get_node("Dabik")
	t += 1
	match t:
		3:
			a.wait_before_start = 450
			a.rival.position.x = 1.25
			key(a,KEY_F)
			check(a.action=="" and a.surge==0,"empty surge")
			Input.action_press("jump")
		5: Input.action_release("jump")
		16: key(a,KEY_J)
		20: check(a.air and a.enemy_hp==100 and a.sprite.texture==a.ART,"no premature aerial hit")
		56:
			check(a.enemy_hp==91 and a.surge==20 and not a.air,"single landing hit")
			a.rival.position.z = 2.2
			Input.action_press("jump")
		58: Input.action_release("jump")
		70: pad(a,JOY_BUTTON_X)
		110:
			check(a.enemy_hp==91 and a.is_on_floor(),"lane miss")
			a.rival.position = Vector3(1.4,0,0)
			pad(a,JOY_BUTTON_LEFT_SHOULDER)
		138:
			check(a.position.x>a.rival.position.x and a.primed and a.mana<110,"step behind and spend")
			key(a,KEY_Q)
			check(a.action=="","cooldown")
			key(a,KEY_J)
		154: check(not a.primed and a.bleed_ticks>0,"consume next hit")
		184:
			a.mana = 0
			key(a,KEY_E)
			check(a.action=="","insufficient mana")
			a.mana = 120
			pad(a,JOY_BUTTON_RIGHT_SHOULDER)
		208:
			check(a.decoy>0 and a.echo_sprite.visible,"clone visible")
			a.wait_before_start = 0
			a.rival.position = a.position-Vector3.RIGHT*1.2
			a.windup = 2
			a.rival.flip_h = false
		216:
			check(a.hp==100,"clone draws counter")
			key(a,KEY_TAB)
		250:
			check(a.gear.slot==1 and a.sprite.texture==a.gear.current.guard,"equipment and stance")
			check(a.enemy_hp==76,"bleed ticks three times")
			a.wait_before_start = 400
			a.surge = 100
			pad(a,JOY_BUTTON_RIGHT_STICK)
		409:
			check(not a.decoy and not a.echo_sprite.visible,"clone expiration")
			check(a.action=="domain" and a.surge==0 and a.wait_before_start==400,"time freeze")
		495:
			check(a.action=="" and a.enemy_hp==46 and a.sprite.visible,"six pulses and recovery")
			pad(a,JOY_BUTTON_LEFT_STICK)
		525:
			check(a.gear.slot==0,"swap back")
			quit(1 if failed else 0)
	return false
