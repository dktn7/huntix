extends Control
var actor
const GOLD := Color("ffc77e")
const LILAC := Color("d4afff")
const INK := Color("100e20ec")
func _process(_dt):
	queue_redraw()

func label(pos, text, size_px, tint, width=0):
	draw_string(ThemeDB.fallback_font,pos,text,HORIZONTAL_ALIGNMENT_CENTER if width else HORIZONTAL_ALIGNMENT_LEFT,width,size_px,tint)

func _draw():
	var a = actor
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	for side in 2:
		var x := 800 if side else 48
		var health: int = a.enemy_hp if side else a.hp
		var hue := LILAC if side else GOLD
		draw_rect(Rect2(x,34,432,64),INK)
		label(Vector2(x+16,62),"BREACH ECHO" if side else "DABIK",18,hue)
		label(Vector2(x+376,62),str(health),18,Color.WHITE)
		draw_rect(Rect2(x+16,74,400,9),Color("48354b"))
		draw_rect(Rect2(x+16,74,health*4,9),hue)
	draw_rect(Rect2(64,90,400*(1-a.cooldown/a.RECHARGE),3),LILAC)
	draw_rect(Rect2(506,34,268,64),INK)
	label(Vector2(506,74),str(a.combo)+"  HIT" if a.combo else "CITY BREACH",22,Color.WHITE,268)
	if a.windup and not a.decoy:
		var p := cam.unproject_position(a.rival.position+Vector3.UP*3.05)
		draw_rect(Rect2(p-Vector2(48,20),Vector2(96,26)),INK)
		label(p-Vector2(48,1),"DODGE",15,GOLD,96)
		draw_rect(Rect2(p-Vector2(48,-6),Vector2(96*(1-a.windup/36.0),4)),GOLD)
	if a.flash:
		var p := cam.unproject_position(a.impact)
		var r: float = 1-a.flash/11.0
		for i in 11:
			var v := Vector2.from_angle(i*TAU/11.0+0.21)
			draw_line(p+v*r*46,p+v*(r*46+(1-r)*(37 if i%2 else 19)),GOLD if i%2 else Color.WHITE,3*(1-r),true)
	if a.ending>38:
		draw_rect(Rect2(455,135,370,68),INK)
		label(Vector2(455,178),"BREACH CLEARED" if a.hp else "HUNTER DOWN",27,GOLD,370)
	var guide := "WASD  Move     J  Light / Plunge     K  Heavy     Shift  Blink     Space  Jump     R  Restart"
	if a.using_pad: guide = "Stick  Move     X  Light / Plunge     Y  Heavy     B  Blink     A  Jump     Start  Restart"
	draw_rect(Rect2(170,596,940,100),INK)
	label(Vector2(170,679),guide,16,Color.WHITE,940)
	var keys := ["LB","RB","RS","LS"] if a.using_pad else ["Q","E","F","Tab"]
	var spells := ["Step","Clone","Domain",a.gear.current.label]
	for i in 4:
		var x := 190+230*i
		var timer: int = a.clocks[["step","clone","domain","swap"][i]]
		var name_tag: String = keys[i]+"   "+spells[i]
		if timer: name_tag += "  %.1fs" % (timer/60.0)
		var active: bool = (not timer and (i!=2 or a.surge==100))
		label(Vector2(x,628),name_tag,17,GOLD if active else Color("a39cad"),210)
		var fill: float = [a.mana/120.0,a.mana/120.0,a.surge/100.0,1.0][i]
		draw_rect(Rect2(x,640,210,4),Color("413952"))
		draw_rect(Rect2(x,640,210*fill,4),Color("80dbff") if i<2 or (i==3 and a.gear.slot) else LILAC)
	var status := "MP %d   /   Surge %d%%" % [int(a.mana),a.surge]
	if a.warn_ticks: status = a.warning
	elif a.action=="domain": status="Monarch’s Domain   %.1fs" % ((240-a.age)/60.0)
	elif a.primed: status="Shadow Step   ·   Ready"
	elif a.bleed_ticks: status="Bleed"
	elif a.decoy: status="Clone   %.1fs" % (a.decoy/60.0)
	draw_rect(Rect2(506,100,268,33),INK)
	label(Vector2(506,123),status,16,LILAC,268)
