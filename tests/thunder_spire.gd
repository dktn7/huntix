extends SceneTree

## The Thunder Spire is a lane through a storm: fused stone underfoot, crystal
## outgrowths leaning in over it, and no human remnant anywhere. This checks the
## place exists and that its shape comes from the spec rather than from numbers in
## the script.

var passed := 0
var failed := 0
var city
var tick := 0


func _initialize() -> void:
	change_scene_to_file("res://thunder_spire.tscn")


func _physics_process(_delta: float) -> bool:
	if not current_scene:
		return false
	city = current_scene
	tick += 1
	if tick < 4:
		return false
	verify(city.name == "ThunderSpire", "the Thunder Spire scene loads")
	verify(city.sections.size() >= 4, "the lane is built from its own layout spec")
	var band: Dictionary = city.layout.get("walkable", {})
	var contained := true
	for section in city.sections:
		if float(section.north) > float(band.north) or float(section.south) < float(band.south):
			contained = false
	verify(contained, "every section contains the walkable band, so no edge moves into the hunter")
	verify(city.debris.size() > 20, "the storm holds crystal outgrowths up")
	verify(city.cracks.size() > 10, "the stone carries lightning scars")
	verify(city.entry_portal != null and city.exit_portal != null, "the run starts and ends at a portal")
	verify(city.exit_open == false, "the way out is shut until the zone is cleared")
	var stage = city.get_node_or_null("Stage")
	verify(stage != null and int(stage.zone) == 4, "the stage runs zone 4")
	# This zone stages no reveal panel, so the stage has to fall through to the
	# direct spawn instead of calling begin() on a Control that has no script.
	verify(not stage._has_entrance(), "the zone supplies no entrance panel, and the stage knows it")
	stage.state = Stage.RUNNING
	stage._spawn_boss()
	verify(stage.boss != null, "the boss still arrives without an entrance sequence")
	# Winning has to release the hunter as well as open the portal: the arena's
	# east boundary is the stage's, and the portal sits past it.
	city._on_run_finished(true)
	verify(city.exit_open and city.hunter.exit_open, "clearing the zone releases the hunter to the way out")
	print("TOTAL pass=%d fail=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)
	return true


func verify(ok: bool, what: String) -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what)
