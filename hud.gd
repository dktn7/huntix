extends Control

@onready var actor = $"../../Dabik"
@onready var health: Health = actor.health
const INK = Color("0b0d1ae8")
const GOLD = Color("ffc277")
const VIOLET = Color("c3a0ff")
const HP_LOW = Color("ff6b78")
# Cached from the health signal so drawing never reads gameplay state directly.
var health_ratio := 1.0
var health_text := ""

func _ready():
	if health:
		health.health_changed.connect(_on_health_changed)
		_on_health_changed(health.current_health, health.max_health)

func _on_health_changed(current: float, maximum: float):
	health_ratio = clampf(current / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	health_text = "%d / %d" % [roundi(current), roundi(maximum)]
	queue_redraw()

func _process(_dt):
	queue_redraw()

func label_at(pos, text, height, tint):
	draw_string(ThemeDB.fallback_font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,height,tint)

func _draw():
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
	var prompt := "L STICK   Move      A   Jump      B   Blink" if actor.using_pad else "WASD   Move      SPACE   Jump      SHIFT   Blink"
	draw_rect(Rect2(30,size.y-66,390,36),INK)
	label_at(Vector2(44,size.y-42),prompt,15,Color.WHITE)
