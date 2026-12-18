extends SceneTree

# Recolours an enemy sheet for one zone, so every body reads as that zone's
# without a second drawing of it. The silhouettes, the ink lines and the frame
# layout are the base sheet's; only the palette moves: the plate is nudged toward
# the zone's neutrals and the hot cracks — the ember orange every body carries —
# take the zone's energy colour.
#
#   godot --headless --script tools/zone_sheets.gd
#
# Writes art/enemies/<kind>-sheet-<zone>.png. The manifest is shared with the base
# sheet, because a recolour keeps the cells exactly where they were.

## A pixel counts as one of the body's hot cracks when it is saturated, bright
## enough to glow, and sits in the ember band of the wheel.
const HOT_SATURATION := 0.30
const HOT_HUE := 0.14
const HOT_HUE_BACK := 0.90
const HOT_LUMA := 0.16
## How far the rest of the body is pulled toward the zone's own colour. Small on
## purpose: the plate has to stay the plate.
const PLATE_PULL := 0.30
## How hard the cracks are pushed to the zone's energy colour.
const ENERGY_MIX := 0.92

const KINDS := ["grunt", "ranged", "bruiser", "husk"]

## The zone notes' own palette, as a fill light and as what the gate energy in
## that zone glows. Ruin Den is the faint green seeping through its cracks, Shadow
## Core the violet void with white cracks, Thunder Spire the electric blue storm.
const ZONES := {
	2: {"energy": Color(0.45, 1.0, 0.58), "plate": Color(0.93, 1.0, 0.95)},
	3: {"energy": Color(0.74, 0.44, 1.0), "plate": Color(0.95, 0.93, 1.0)},
	4: {"energy": Color(0.55, 0.92, 1.0), "plate": Color(0.92, 0.96, 1.0)},
}

var missed := 0


func _initialize() -> void:
	for kind in KINDS:
		var from := "res://art/enemies/%s-sheet.png" % kind
		var base := Image.load_from_file(ProjectSettings.globalize_path(from))
		if base == null:
			print("MISSING ", from)
			missed += 1
			continue
		base.convert(Image.FORMAT_RGBA8)
		for zone in ZONES:
			var out := _recolour(base, ZONES[zone]["energy"], ZONES[zone]["plate"])
			var to := "res://art/enemies/%s-sheet-%d.png" % [kind, zone]
			var error := out.save_png(ProjectSettings.globalize_path(to))
			if error != OK:
				print("FAIL saving ", to)
				missed += 1
				continue
			print("PASS wrote ", to)
	quit(0 if missed == 0 else 1)


func _recolour(image: Image, energy: Color, plate: Color) -> Image:
	var out := Image.create(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in image.get_height():
		for x in image.get_width():
			var colour := image.get_pixel(x, y)
			if colour.a <= 0.02:
				continue
			var luma := colour.r * 0.2126 + colour.g * 0.7152 + colour.b * 0.0722
			var body := Color(
				colour.r * plate.r, colour.g * plate.g, colour.b * plate.b, colour.a)
			body = body.lerp(Color(colour.r, colour.g, colour.b, colour.a), 1.0 - PLATE_PULL)
			var glow := _glow(colour, luma)
			if glow > 0.0:
				# Keep the crack's own brightness: a white-hot core stays white-hot,
				# it just burns a different colour.
				var lit := energy * maxf(luma, 0.50) * 1.30
				lit.a = colour.a
				body = body.lerp(lit, glow * ENERGY_MIX)
			body.a = colour.a
			out.set_pixel(x, y, body)
	return out


## How much of this pixel is one of the body's ember cracks, from 0 to 1.
func _glow(colour: Color, luma: float) -> float:
	var top := maxf(colour.r, maxf(colour.g, colour.b))
	if top <= 0.01:
		return 0.0
	var saturation := (top - minf(colour.r, minf(colour.g, colour.b))) / top
	if saturation < HOT_SATURATION or luma < HOT_LUMA:
		return 0.0
	var hue := colour.h
	if hue > HOT_HUE and hue < HOT_HUE_BACK:
		return 0.0
	var by_saturation := clampf((saturation - HOT_SATURATION) / 0.30, 0.0, 1.0)
	var by_light := clampf((luma - HOT_LUMA) / 0.28, 0.0, 1.0)
	return by_saturation * by_light
