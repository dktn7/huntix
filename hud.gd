extends Control

@onready var actor = $"../../Dabik"
@onready var health: Health = actor.health
@onready var respawn: Respawn = actor.get_node_or_null("Respawn")
const INK = Color("0b0d1ae8")
const GOLD = Color("ffc277")
const VIOLET = Color("c3a0ff")
const MANA = Color("8b7bff")
const HP_LOW = Color("ff6b78")
## Health reads green while it is healthy, amber through the middle and red when
## it is low, so the bar says how much trouble the hunter is in at a glance.
const HP_OK = Color("6ee7a0")
const MUTED = Color("c9c2d6")
const LOCKED = Color("6d6680")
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
# Seconds since the stage ended, for the result animation.
var result_time := 0.0
# Boss kill rank and drop bonus shown on the clear splash and result panel.
var result_rank := ""
var result_bonus_essence := 0
var result_bonus_xp := 0
# Essence and upgrades, cached from their signals.
var essence: Essence
var upgrades: Upgrades
var essence_text := ""
var upgrade_lines := PackedStringArray()
# Mana and spells, cached from the Magic node.
var magic: Magic
var mana_ratio := 1.0
var mana_text := ""
var spell_lines := PackedStringArray()
# Hunter level and XP, cached from the Levels node.
var levels: Levels
var level_text := ""
var xp_ratio := 0.0
# Zone boss, cached from stage.boss_started and its health signal.
var boss: Boss
var boss_name := ""
var boss_title := ""
var boss_ratio := 1.0
var boss_phase := 1
# Level-up flash: time left, title and sub line.
var level_flash_time := 0.0
var level_flash_title := ""
var level_flash_sub := ""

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
		stage.boss_started.connect(_on_boss_started)
		levels = stage.get_node_or_null("Levels") as Levels
		if levels:
			levels.changed.connect(_refresh_levels)
			levels.leveled.connect(_on_leveled)
		var cards := stage.get_node_or_null("Cards") as Cards
		if cards:
			cards.changed.connect(_refresh_spells)
			cards.offered.connect(_on_cards_offered)
		_refresh_stage()
		_refresh_essence()
		_refresh_levels()
	magic = actor.get_node_or_null("Magic") as Magic
	if magic:
		magic.mana_changed.connect(_on_mana_changed)
		magic.spell_cast.connect(_on_spell_cast)
		_on_mana_changed(magic.mana, magic.max_mana)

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
	var total: int = stage.waves().size()
	if stage.state == Stage.IDLE:
		stage_wave = ""
	elif stage.route_open:
		stage_wave = "CLEAR"
	elif stage.boss_alive():
		stage_wave = "BOSS FIGHT"
	else:
		stage_wave = "WAVE %d / %d" % [clampi(stage.wave, 1, total), total]
	stage_kills = "KILLS %d / %d" % [stage.kills, stage.kill_total()]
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

func _on_mana_changed(current: float, maximum: float):
	mana_ratio = clampf(current / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	mana_text = "MANA %d / %d" % [roundi(current), roundi(maximum)]
	_refresh_spells()
	queue_redraw()


func _on_spell_cast(_id: StringName):
	_refresh_spells()
	queue_redraw()


func _refresh_spells():
	spell_lines = PackedStringArray()
	if magic == null:
		return
	for id in [Magic.STEP, Magic.CLONE]:
		var line := "%s  %s" % [magic.hint_of(id), magic.title_of(id)]
		if not magic.is_unlocked(id):
			line += "  LV %d" % Magic.CLONE_LEVEL
		elif id == Magic.STEP and magic.mod_double_blink:
			line += "  x%d" % magic.step_charges
		spell_lines.append(line)
	queue_redraw()


func _refresh_levels():
	if levels == null:
		return
	xp_ratio = levels.progress()
	if levels.is_max():
		level_text = "LEVEL %d   MAX" % levels.level
	else:
		level_text = "LEVEL %d   XP %d / %d" % [levels.level, levels.xp, levels.next_threshold()]
	queue_redraw()


func _on_cards_offered(_choices: Array, _level: int):
	# The card screen replaces the level-up flash while a pick is open.
	level_flash_time = 0.0
	queue_redraw()


func _on_boss_started(started: Boss):
	boss = started
	boss_name = started.display_name
	boss_title = started.display_title
	boss_phase = started.phase
	boss_ratio = 1.0
	if started.health:
		boss_ratio = clampf(started.health.current_health / started.health.max_health, 0.0, 1.0) if started.health.max_health > 0.0 else 0.0
		started.health.health_changed.connect(_on_boss_health_changed)
	started.phase_changed.connect(_on_boss_phase_changed)
	queue_redraw()


func _on_boss_health_changed(current: float, maximum: float):
	boss_ratio = clampf(current / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	queue_redraw()


func _on_boss_phase_changed(phase: int):
	boss_phase = phase
	queue_redraw()


func _on_leveled(level: int):
	level_flash_time = 2.0
	level_flash_title = "LEVEL %d" % level
	level_flash_sub = "SHADOW CLONE UNLOCKED" if level >= Magic.CLONE_LEVEL else "+%d MAX MANA" % int(Magic.LEVEL_MANA_BONUS)
	queue_redraw()


func _on_stage_finished(won: bool):
	result_visible = true
	result_time = 0.0
	result_won = won
	result_title = "ZONE CLEAR" if won else "STAGE FAILED"
	result_rank = ""
	result_bonus_essence = 0
	result_bonus_xp = 0
	var dealt := 0
	var taken := 0
	var gained := 0
	if stage.stats:
		dealt = roundi(stage.stats.damage_dealt)
		taken = roundi(stage.stats.damage_taken)
		gained = stage.stats.essence_earned
	result_lines = PackedStringArray([
		"KILLS %d / %d" % [stage.kills, stage.kill_total()],
		"TIME %s" % clock_text(stage.elapsed),
		"DOWNS %d / %d" % [stage.deaths, stage.max_deaths],
		"DAMAGE DEALT %d" % dealt,
		"DAMAGE TAKEN %d" % taken,
		"ESSENCE %d" % gained,
	])
	if won and stage.boss_grade != "":
		result_rank = stage.boss_grade
		result_bonus_essence = stage.boss_bonus_essence
		result_bonus_xp = stage.boss_bonus_xp
		result_lines.append("VRAEL RANK %s   +%d ESSENCE   +%d XP" % [result_rank, result_bonus_essence, result_bonus_xp])
	_refresh_stage()

func clock_text(seconds: float) -> String:
	var whole := maxi(0, int(seconds))
	return "%d:%02d" % [whole / 60, whole % 60]

func _process(dt):
	if downed and respawn:
		downed_left = respawn.time_left
	if result_visible:
		result_time += dt
	if level_flash_time > 0.0:
		level_flash_time = maxf(0.0, level_flash_time - dt)
	queue_redraw()

func label_at(pos, text, height, tint):
	draw_string(ThemeDB.fallback_font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,height,tint)

func centered(text, y, height, tint):
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(font, Vector2((size.x - width) * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)

func _draw_phase_flare():
	var t := boss.transition_progress()
	var camera := get_viewport().get_camera_3d()
	if not camera or t >= 1.0: return
	var center := camera.unproject_position(boss.global_position + Vector3.UP*2.35)
	var unit := size.y/camera.size
	var burst := smoothstep(.0,.24,t)*(1.0-smoothstep(.28,.94,t))
	draw_rect(Rect2(Vector2.ZERO,size),Color(.04,.015,.08,.36*burst))
	for i in 26:
		var f := i/26.0
		draw_circle(center,unit*(3.6-3.45*f),Color(1,.76+.24*f,.47+.53*f,burst*(.013+.20*f*f)))
	var radius := unit*(.3+3.7*(1.0-pow(1.0-t,3)))
	draw_arc(center,radius,0,TAU,80,Color(1,.89,.68,burst*.7),2.0,true)
	for i in 18:
		var ray := Vector2.from_angle(i*TAU/18+.13)
		var base := center+ray*radius*.42
		var side := ray.orthogonal()*unit*.06
		var tip := center+ray*radius*(.88+.31*sin(23*i))
		draw_colored_polygon([base-side,tip,base+side],Color(1,.97,.9,.85*burst))


func _draw():
	if is_instance_valid(boss) and boss.phase == 2:
		_draw_phase_flare()
	# The dim goes under the HUD, so the plate and the bar stay easy to read.
	if result_visible:
		if result_won:
			draw_rect(Rect2(Vector2.ZERO,size),Color("06060ac2"))
		else:
			draw_rect(Rect2(Vector2.ZERO,size),Color(0.08,0.02,0.035,0.82))
	elif downed:
		draw_rect(Rect2(Vector2.ZERO,size),Color("140c1caa"))
	elif paused:
		# The PauseMenu node draws the legacy pause screen over the HUD.
		pass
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
	draw_rect(Rect2(38,113,233*health_ratio,4),_health_colour(health_ratio))
	label_at(Vector2(30,134),health_text,11,Color("9d94ad"))
	# Mana shares the health line: bar under it, value on the right.
	if mana_text != "":
		var manaw := ThemeDB.fallback_font.get_string_size(mana_text,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
		label_at(Vector2(275-manaw,134),mana_text,11,MANA)
		draw_rect(Rect2(30,140,245,10),INK)
		draw_rect(Rect2(30,140,4,10),VIOLET)
		draw_rect(Rect2(38,143,233*mana_ratio,4),MANA)
	# Essence and the two upgrades; keys 1 and 2 buy them.
	if essence_text != "":
		draw_rect(Rect2(30,158,245,64),INK)
		draw_rect(Rect2(30,158,4,64),VIOLET)
		label_at(Vector2(44,176),essence_text,13,GOLD)
		var row := 0
		for line in upgrade_lines:
			var tint := MUTED
			if upgrades and row < Upgrades.IDS.size():
				var id: StringName = Upgrades.IDS[row]
				if upgrades.level_of(id) >= Upgrades.MAX_LEVEL:
					tint = VIOLET
				elif upgrades.can_buy(id):
					tint = GOLD
			label_at(Vector2(44,192+row*16),line,11,tint)
			row += 1
	# Hunter level, XP bar and the two shadow spells.
	if level_text != "":
		draw_rect(Rect2(30,230,245,62),INK)
		draw_rect(Rect2(30,230,4,62),VIOLET)
		label_at(Vector2(44,248),level_text,13,GOLD)
		draw_rect(Rect2(44,254,217,4),Color("484354"))
		draw_rect(Rect2(44,254,217*xp_ratio,4),GOLD)
		var spell_row := 0
		for line in spell_lines:
			var tint := MUTED
			if magic and spell_row < 2:
				var sid: StringName = Magic.STEP if spell_row == 0 else Magic.CLONE
				if not magic.is_unlocked(sid):
					tint = LOCKED
				elif magic.can_cast(sid):
					tint = GOLD
			label_at(Vector2(44,271+spell_row*15),line,11,tint)
			spell_row += 1
	var x := size.x-250
	# Keep progress and the way out together, clear of the fighting floor.
	if stage and stage.state != Stage.IDLE:
		draw_rect(Rect2(x,28,220,50),INK)
		draw_rect(Rect2(x,28,4,50),GOLD)
		label_at(Vector2(x+16,49),stage_wave + "   " + stage_kills,13,Color.WHITE)
		label_at(Vector2(x+16,66),stage_time + "   " + stage_downs,12,Color("9d94ad"))
		if stage.route_open and stage.state == Stage.RUNNING and not paused and not downed:
			draw_rect(Rect2(x,80,220,30),INK)
			var direction := "RETURN TO ROAD   ↑" if actor.position.z > actor.LIMIT.y else "CONTINUE   →"
			label_at(Vector2(x+16,100),direction,13,Color("84ffcd"))
	var prompt := "L STICK Move    A Jump    B Blink    X Light    Y Heavy    RB Spell" if actor.using_pad else "WASD Move    SPACE Jump    SHIFT Blink    J Light    K Heavy    E Spell"
	draw_rect(Rect2(30,size.y-66,640,36),INK)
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
	if boss != null and is_instance_valid(boss) and stage and stage.state == Stage.RUNNING and not result_visible:
		_draw_boss_bar()
	if level_flash_time > 0.0 and not result_visible:
		_draw_level_flash()
	if result_visible:
		_draw_result()


func _draw_boss_bar() -> void:
	var font := ThemeDB.fallback_font
	var w := maxf(360.0, minf(460.0, size.x - 600.0))
	var rect := Rect2((size.x - w) * 0.5, 24, w, 56)
	var fire := Color("ff7a3c")
	draw_rect(rect, INK)
	draw_rect(rect, Color(1, 1, 1, 0.16), false, 1.0)
	draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), fire)
	label_at(Vector2(rect.position.x + 16, rect.position.y + 22), boss_name, 16, GOLD)
	var phase_text := "PHASE 2" if boss_phase >= 2 else "PHASE 1"
	var pw := font.get_string_size(phase_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	label_at(Vector2(rect.end.x - 16 - pw, rect.position.y + 20), phase_text, 10, HP_LOW if boss_phase >= 2 else MUTED)
	var tw := font.get_string_size(boss_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	label_at(Vector2(rect.end.x - 16 - tw, rect.position.y + 30), boss_title, 10, MUTED)
	var bar := Rect2(rect.position.x + 16, rect.position.y + 40, rect.size.x - 32, 8)
	draw_rect(bar, Color("484354"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * boss_ratio, bar.size.y)), fire.lerp(Color("ff3c2e"), clampf(1.0 - boss_ratio, 0.0, 1.0)))
	var mark := bar.position.x + bar.size.x * Boss.PHASE_TWO_AT
	draw_line(Vector2(mark, bar.position.y - 2), Vector2(mark, bar.end.y + 2), Color(1, 1, 1, 0.55), 1.0)


func _draw_level_flash() -> void:
	var font := ThemeDB.fallback_font
	var alpha := 1.0
	var rise := 0.0
	var age := 2.0 - level_flash_time
	if age < 0.2:
		alpha = clampf(age / 0.2, 0.0, 1.0)
		rise = 10.0 * (1.0 - alpha)
	elif level_flash_time < 0.4:
		alpha = clampf(level_flash_time / 0.4, 0.0, 1.0)
	if alpha <= 0.0:
		return
	var w := 340.0
	var h := 78.0
	var rect := Rect2((size.x - w) * 0.5, size.y * 0.77 - h * 0.5 + rise, w, h)
	draw_rect(rect, _fade(INK, alpha))
	draw_rect(rect, Color(1, 1, 1, 0.16 * alpha), false, 1.0)
	draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), _fade(VIOLET, alpha))
	centered(level_flash_title, rect.position.y + 38, 28, _fade(GOLD, alpha))
	centered(level_flash_sub, rect.position.y + 60, 12, _fade(VIOLET, alpha))


func _result_rect() -> Rect2:
	var w := 460.0
	var h := 244.0 + 24.0 * maxf(0.0, float(result_lines.size() - 6))
	return Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h)


## The health bar's colour: green at full, amber at half, red as it runs out.
func _health_colour(ratio: float) -> Color:
	if ratio >= 0.5:
		return GOLD.lerp(HP_OK, clampf((ratio - 0.5) * 2.0, 0.0, 1.0))
	return HP_LOW.lerp(GOLD, clampf(ratio * 2.0, 0.0, 1.0))


func _fade(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)


func _draw_result() -> void:
	if result_won and result_time < 2.4:
		_draw_clear_splash()
		return
	var alpha := clampf((result_time - 2.4) / 0.3, 0.0, 1.0) if result_won else clampf(result_time / 0.25, 0.0, 1.0)
	if alpha <= 0.0:
		return
	var rect := _result_rect()
	var accent := VIOLET if result_won else HP_LOW
	draw_rect(rect, Color(0.039, 0.043, 0.071, 0.95 * alpha))
	draw_rect(rect, Color(1, 1, 1, 0.16 * alpha), false, 1.0)
	draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), _fade(accent, alpha))
	centered(result_title, rect.position.y + 52, 32, _fade(GOLD if result_won else HP_LOW, alpha))
	label_at(Vector2(rect.position.x + 24, rect.position.y + 72), "RUN SUMMARY", 11, Color(1, 1, 1, 0.55 * alpha))
	var y := rect.position.y + 102
	for line in result_lines:
		centered(line, y, 15, _fade(MUTED, alpha))
		y += 21
	centered("R   RESTART", rect.end.y - 14, 13, _fade(Color("9d94ad"), alpha))


func _draw_clear_splash() -> void:
	var font := ThemeDB.fallback_font
	var alpha := 1.0
	var rise := 0.0
	if result_time < 0.35:
		var p := clampf(result_time / 0.35, 0.0, 1.0)
		alpha = p
		rise = (1.0 - (1.0 - pow(1.0 - p, 3.0))) * 12.0
	elif result_time > 2.0:
		alpha = clampf(1.0 - (result_time - 2.0) / 0.4, 0.0, 1.0)
	if alpha <= 0.0:
		return
	var cy := size.y * 0.30 + rise
	var title := "ZONE CLEAR"
	var title_height := 72
	centered(title, cy + 16, title_height, _fade(GOLD, alpha))
	var title_width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_height).x
	var rule_y := cy - 8.0
	var left_end := (size.x - title_width) * 0.5 - 28.0
	var right_start := (size.x + title_width) * 0.5 + 28.0
	draw_line(Vector2(left_end - 90.0, rule_y), Vector2(left_end, rule_y), _fade(VIOLET, alpha), 1.0)
	draw_line(Vector2(right_start, rule_y), Vector2(right_start + 90.0, rule_y), _fade(VIOLET, alpha), 1.0)
	centered("VRAEL DEFEATED", cy + 58, 13, _fade(MUTED, alpha))
	if result_rank != "":
		centered("RANK %s   +%d ESSENCE   +%d XP" % [result_rank, result_bonus_essence, result_bonus_xp], cy + 82, 12, _fade(GOLD, alpha))
