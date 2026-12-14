extends Control

@onready var actor = $"../../Dabik"
@onready var health: Health = actor.health
@onready var respawn: Respawn = actor.get_node_or_null("Respawn")
const INK = Color("0b0d1ae8")
const GOLD = Color("ffc277")
const VIOLET = Color("c3a0ff")
const HP_LOW = Color("ff6b78")
const MUTED = Color("c9c2d6")
# Cached from the health signal so drawing never reads gameplay state directly.
var health_ratio := 1.0
var health_text := ""
# Downed and pause state, kept in step by signals and the respawn timer.
var downed := false
var downed_left := 0.0
var paused := false

func _ready():
	if health:
		health.health_changed.connect(_on_health_changed)
		_on_health_changed(health.current_health, health.max_health)
	if respawn:
		respawn.death_started.connect(_on_death_started)
		respawn.respawned.connect(_on_respawned)
	var game := get_node_or_null("../../GameState") as GameState
	if game:
		game.paused_changed.connect(_on_paused_changed)

func _on_health_changed(current: float, maximum: float):
	health_ratio = clampf(current / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	health_text = "%d / %d" % [roundi(current), roundi(maximum)]
	queue_redraw()

func _on_death_started():
	downed = true
	downed_left = respawn.respawn_delay if respawn else 0.0

func _on_respawned():
	downed = false
	downed_left = 0.0

func _on_paused_changed(value: bool):
	paused = value
	queue_redraw()

func _process(_dt):
	if downed and respawn:
		downed_left = respawn.time_left
	queue_redraw()

func label_at(pos, text, height, tint):
	draw_string(ThemeDB.fallback_font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,height,tint)

func centered(text, y, height, tint):
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(font, Vector2((size.x - width) * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)

func _draw():
	# The dim goes under the HUD, so the plate and the bar stay easy to read.
	if downed:
		draw_rect(Rect2(Vector2.ZERO,size),Color("140c1caa"))
	elif paused:
		draw_rect(Rect2(Vector2.ZERO,size),Color("0b0d1ac2"))
	draw_rect(Rect2(30,28,245,74),INK)
	draw_rect(Rect2(30,28,4,74),VIOLET)
	draw_texture_rect(preload("res://art/huntix-logo.png"),Rect2(36,31,68,68),false)
	label_at(Vector2(108,59),"DABIK",21,Color.WHITE)
	label_at(Vector2(108,78),"SHADOW STRIKER",11,VIOLET)
	draw_rect(Rect2(108,86,145,4),Color("484354"))
	draw_rect(Rect2(108,86,145*(1-actor.cooldown/actor.RECHARGE),4),VIOLET)
	# Health repeats the nameplate style: dark plate, violet edge, warm fill.
	draw_rect(Rect2(30,110,245,10),INK)
	draw_rect(Rect2(30,110,4,10),VIOLET)
	draw_rect(Rect2(38,113,233*health_ratio,4),HP_LOW.lerp(GOLD,clampf(health_ratio*2.0,0.0,1.0)))
	label_at(Vector2(30,134),health_text,11,Color("9d94ad"))
	var x := size.x-250
	draw_rect(Rect2(x,28,220,46),INK)
	label_at(Vector2(x+16,58),"01",19,GOLD)
	draw_line(Vector2(x+55,38),Vector2(x+55,64),GOLD,2)
	label_at(Vector2(x+72,58),"CITY BREACH",18,Color.WHITE)
	var prompt := "L STICK   Move      A   Jump      B   Blink      X   Light      Y   Heavy" if actor.using_pad else "WASD   Move      SPACE   Jump      SHIFT   Blink      J   Light      K   Heavy"
	draw_rect(Rect2(30,size.y-66,600,36),INK)
	label_at(Vector2(44,size.y-42),prompt,15,Color.WHITE)
	var hint := "ESC   PAUSE      R   RESTART"
	var hint_width := ThemeDB.fallback_font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	var hint_x := size.x - hint_width - 44
	draw_rect(Rect2(hint_x-14,size.y-54,hint_width+28,26),INK)
	label_at(Vector2(hint_x,size.y-36),hint,13,Color("9d94ad"))
	# The respawn countdown fills the gap until the death animation exists.
	if downed:
		centered("DOWNED",size.y*0.5,44,HP_LOW)
		centered("RESPAWN IN %.1f" % maxf(downed_left,0.0),size.y*0.5+28,16,MUTED)
	if paused:
		centered("PAUSED",size.y*0.5,44,VIOLET)
		centered("ESC   RESUME      R   RESTART",size.y*0.5+28,15,MUTED)
