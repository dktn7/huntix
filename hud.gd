extends Control

@onready var actor = $"../../Dabik"
@onready var health: Health = actor.health
@onready var respawn: Respawn = actor.get_node_or_null("Respawn")
const INK = Color("0b0d1ae8")
const GOLD = Color("ffc277")
const VIOLET = Color("c3a0ff")
const HP_LOW = Color("ff6b78")
const MUTED = Color("c9c2d6")
const BG_GAME_OVER := preload("res://art/ui/bg-game-over.jpeg")
const BG_PAUSE := preload("res://art/ui/bg-pause.jpeg")
const ZONE_CLEAR := preload("res://art/ui/ui-zone-clear.jpeg")
const MISSION_FAILED := preload("res://art/ui/ui-mission-failed.jpeg")
# Cached from the health signal so drawing never reads gameplay state directly.
var health_ratio := 1.0
var health_text := ""
# Downed and pause state, kept in step by signals and the respawn timer.
var downed := false
var downed_left := 0.0
var paused := false
# Stage state, cached from the stage signals.
var stage: Stage
var stage_wave := ""
var stage_kills := ""
var stage_time := ""
var stage_downs := ""
var result_visible := false
var result_won := false
var result_title := ""
var result_lines := PackedStringArray()
# Seconds since the stage ended, for the legacy splash animation.
var result_time := 0.0
# Essence and upgrades, cached from their signals.
var essence: Essence
var upgrades: Upgrades
var essence_text := ""
var upgrade_lines := PackedStringArray()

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
	stage = get_node_or_null("../../Stage") as Stage
	if stage:
		stage.changed.connect(_refresh_stage)
		stage.finished.connect(_on_stage_finished)
		essence = stage.get_node_or_null("Essence") as Essence
		upgrades = stage.get_node_or_null("Upgrades") as Upgrades
		if essence:
			essence.changed.connect(_on_essence_changed)
		if upgrades:
			upgrades.changed.connect(_on_essence_changed)
		_refresh_stage()
		_refresh_essence()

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

func _refresh_stage():
	if stage == null:
		return
	var total: int = Stage.WAVES.size()
	stage_wave = "WAVE %d / %d" % [clampi(stage.wave, 1, total), total] if stage.state != Stage.IDLE else ""
	stage_kills = "KILLS %d / %d" % [stage.kills, Stage.TOTAL]
	stage_downs = "DOWNS %d / %d" % [stage.deaths, stage.max_deaths]
	stage_time = "TIME %s" % clock_text(stage.elapsed)
	queue_redraw()

func _on_essence_changed(_amount = 0):
	_refresh_essence()

func _refresh_essence():
	essence_text = ""
	upgrade_lines = PackedStringArray()
	if essence:
		essence_text = "ESSENCE %d" % essence.amount
	if upgrades:
		var index := 1
		for id in Upgrades.IDS:
			var level: int = upgrades.level_of(id)
			var line := "%d  %s" % [index, upgrades.title_of(id)]
			if level >= Upgrades.MAX_LEVEL:
				line += " MAX"
			else:
				line += " LV %d  %d" % [level, upgrades.cost_of(id)]
			upgrade_lines.append(line)
			index += 1
	queue_redraw()

func _on_stage_finished(won: bool):
	result_visible = true
	result_time = 0.0
	result_won = won
	result_title = "STAGE CLEAR" if won else "STAGE FAILED"
	var dealt := 0
	var taken := 0
	var gained := 0
	if stage.stats:
		dealt = roundi(stage.stats.damage_dealt)
		taken = roundi(stage.stats.damage_taken)
		gained = stage.stats.essence_earned
	result_lines = PackedStringArray([
		"KILLS %d / %d" % [stage.kills, Stage.TOTAL],
		"TIME %s" % clock_text(stage.elapsed),
		"DOWNS %d / %d" % [stage.deaths, stage.max_deaths],
		"DAMAGE DEALT %d" % dealt,
		"DAMAGE TAKEN %d" % taken,
		"ESSENCE %d" % gained,
	])
	_refresh_stage()

func clock_text(seconds: float) -> String:
	var whole := maxi(0, int(seconds))
	return "%d:%02d" % [whole / 60, whole % 60]

func _process(dt):
	if downed and respawn:
		downed_left = respawn.time_left
	if result_visible:
		result_time += dt
	queue_redraw()

func label_at(pos, text, height, tint):
	draw_string(ThemeDB.fallback_font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,height,tint)

func centered(text, y, height, tint):
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(font, Vector2((size.x - width) * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)

func _draw():
	# The dim goes under the HUD, so the plate and the bar stay easy to read.
	if result_visible:
		if result_won:
			draw_rect(Rect2(Vector2.ZERO,size),Color("06060ac2"))
		else:
			_draw_cover(BG_GAME_OVER)
			draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,0.015,0.05,0.35))
	elif downed:
		draw_rect(Rect2(Vector2.ZERO,size),Color("140c1caa"))
	elif paused:
		_draw_cover(BG_PAUSE)
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,0.015,0.04,0.5))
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
	# Essence and the two upgrades; keys 1 and 2 buy them.
	if essence_text != "":
		draw_rect(Rect2(30,144,245,64),INK)
		draw_rect(Rect2(30,144,4,64),VIOLET)
		label_at(Vector2(44,162),essence_text,13,GOLD)
		var row := 0
		for line in upgrade_lines:
			var tint := MUTED
			if upgrades and row < Upgrades.IDS.size():
				var id: StringName = Upgrades.IDS[row]
				if upgrades.level_of(id) >= Upgrades.MAX_LEVEL:
					tint = VIOLET
				elif upgrades.can_buy(id):
					tint = GOLD
			label_at(Vector2(44,178+row*16),line,11,tint)
			row += 1
	var x := size.x-250
	draw_rect(Rect2(x,28,220,46),INK)
	label_at(Vector2(x+16,58),"01",19,GOLD)
	draw_line(Vector2(x+55,38),Vector2(x+55,64),GOLD,2)
	label_at(Vector2(x+72,58),"CITY BREACH",18,Color.WHITE)
	# Wave, kill and clock plate, cached from the stage signals.
	if stage and stage.state != Stage.IDLE:
		draw_rect(Rect2(x,82,220,46),INK)
		label_at(Vector2(x+16,104),stage_wave + "   " + stage_kills,13,Color.WHITE)
		label_at(Vector2(x+16,120),stage_time + "   " + stage_downs,12,Color("9d94ad"))
	var prompt := "L STICK   Move      A   Jump      B   Blink      X   Light      Y   Heavy" if actor.using_pad else "WASD   Move      SPACE   Jump      SHIFT   Blink      J   Light      K   Heavy"
	draw_rect(Rect2(30,size.y-66,600,36),INK)
	label_at(Vector2(44,size.y-42),prompt,15,Color.WHITE)
	var hint := "ESC   PAUSE      R   RESTART"
	var hint_width := ThemeDB.fallback_font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	var hint_x := size.x - hint_width - 44
	draw_rect(Rect2(hint_x-14,size.y-54,hint_width+28,26),INK)
	label_at(Vector2(hint_x,size.y-36),hint,13,Color("9d94ad"))
	# The respawn countdown fills the gap until the death animation exists.
	if downed and not result_visible:
		centered("DOWNED",size.y*0.5,44,HP_LOW)
		centered("RESPAWN IN %.1f" % maxf(downed_left,0.0),size.y*0.5+28,16,MUTED)
	if paused:
		centered("PAUSED",size.y*0.44,46,VIOLET)
		centered("THE HUNT WAITS FOR YOUR COMMAND",size.y*0.44+26,13,Color("d6c4f1"))
		centered("ESC   RESUME      R   RESTART",size.y*0.44+60,15,MUTED)
	if result_visible:
		_draw_result()


func _result_rect() -> Rect2:
	var w := 460.0
	var h := 244.0
	var top := (size.y - h) * 0.5
	if not result_won:
		top = size.y * 0.47
		if top + h > size.y - 12.0:
			top = maxf(size.y * 0.40, size.y - 12.0 - h)
	return Rect2((size.x - w) * 0.5, top, w, h)


func _draw_result() -> void:
	if not result_won:
		_draw_fitted(MISSION_FAILED, Rect2(size.x * 0.08, size.y * 0.045, size.x * 0.84, size.y * 0.40), _pop_scale(), 1.0)
	var rect := _result_rect()
	var accent := VIOLET if result_won else HP_LOW
	draw_rect(rect, Color(0.039, 0.043, 0.071, 0.95))
	draw_rect(rect, Color(1, 1, 1, 0.16), false, 1.0)
	draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), accent)
	centered(result_title, rect.position.y + 52, 32, GOLD if result_won else HP_LOW)
	label_at(Vector2(rect.position.x + 24, rect.position.y + 72), "RUN SUMMARY", 11, Color(1, 1, 1, 0.55))
	var y := rect.position.y + 102
	for line in result_lines:
		centered(line, y, 15, MUTED)
		y += 21
	centered("R   RESTART", rect.end.y - 14, 13, Color("9d94ad"))
	if result_won:
		# Legacy Zone Clear splash: pops in, holds 2 s, fades out over 0.5 s.
		var alpha := 1.0
		if result_time > 2.0:
			alpha = clampf(1.0 - (result_time - 2.0) / 0.5, 0.0, 1.0)
		if alpha > 0.0:
							_draw_fitted(ZONE_CLEAR, Rect2(size.x * 0.1, size.y * 0.1, size.x * 0.8, size.y * 0.8), _pop_scale(), alpha)


func _pop_scale() -> float:
	if result_time >= 0.5:
		return 1.0
	var p := clampf(result_time / 0.5, 0.0, 1.0)
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return maxf(0.05, 0.5 + 0.5 * (1.0 + c3 * pow(p - 1.0, 3.0) + c1 * pow(p - 1.0, 2.0)))


func _draw_fitted(tex: Texture2D, area: Rect2, scale_factor: float, alpha: float) -> void:
	var tex_size := tex.get_size()
	var fit := minf(area.size.x / tex_size.x, area.size.y / tex_size.y) * scale_factor
	var dest := tex_size * fit
	var pos := Vector2(area.position.x + (area.size.x - dest.x) * 0.5, area.position.y + (area.size.y - dest.y) * 0.5)
	draw_texture_rect(tex, Rect2(pos, dest), false, Color(1, 1, 1, alpha))


func _draw_cover(tex: Texture2D) -> void:
	var ts := tex.get_size()
	var s := maxf(size.x / ts.x, size.y / ts.y)
	var src := Rect2((ts.x - size.x / s) * 0.5, (ts.y - size.y / s) * 0.5, size.x / s, size.y / s)
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), src, Color.WHITE)
