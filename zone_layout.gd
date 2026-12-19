extends RefCounted

## The layout half of the zone pipeline: a zone document becomes a layout spec, and
## the spec becomes a walkable shell — floor per section, wall line per section, a
## roof over the back of it. Detail is built on top of this, never instead of it.
##
## The spec is JSON so it can be read, diffed and edited without touching code:
##   res://zones/<zone>.layout.json
##
## A zone builder calls `shell()` with its own block function, so the same layout
## code serves every zone and the zone keeps its own materials.

const SPEC_DIR := "res://zones/"


## Reads `res://zones/<zone>.layout.json` into a spec dictionary.
static func load_spec(zone: String) -> Dictionary:
	var path := SPEC_DIR + zone + ".layout.json"
	if not FileAccess.file_exists(path):
		push_warning("Zone layout missing: " + path)
		return {}
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}


## Every section in the spec, in order, with its numbers resolved.
static func sections(spec: Dictionary) -> Array:
	var out := []
	for raw in spec.get("sections", []):
		out.append({
			"name": str(raw.get("name", "")),
			"x0": float(raw.get("x0", 0.0)),
			"x1": float(raw.get("x1", 0.0)),
			"north": float(raw.get("north", -10.0)),
			"south": float(raw.get("south", 14.0)),
			"ceiling": float(raw.get("ceiling", 8.0)),
			"threshold": float(raw.get("threshold", 0.0)),
		})
	return out


## The section a point belongs to, so anything placed along the zone can ask where
## it is without duplicating the table.
static func section_at(spec: Dictionary, x: float) -> Dictionary:
	var all := sections(spec)
	for section in all:
		if x >= section.x0 and x < section.x1:
			return section
	return all[all.size() - 1] if all.size() > 0 else {}


static func extent(spec: Dictionary) -> Vector2:
	var all := sections(spec)
	if all.is_empty():
		return Vector2.ZERO
	return Vector2(all[0].x0, all[all.size() - 1].x1)


## Builds the shell. `block` takes (position, size, colour) and returns a mesh, the
## same signature every zone builder already has.
static func shell(spec: Dictionary, block: Callable, colours: Dictionary) -> void:
	var earth := str(colours.get("earth", "2a2420"))
	var earth_dark := str(colours.get("earth_dark", "1c1815"))
	var stone := str(colours.get("stone", "403a33"))
	for section in sections(spec):
		var mid_x: float = (section.x0 + section.x1) * 0.5
		var span: float = section.x1 - section.x0
		var north: float = section.north
		var south: float = section.south
		var y: float = section.threshold
		# The floor, one slab per section, so the width changes with the place.
		var slab: Node3D = block.call(Vector3(mid_x, y - 0.18, (north + south) * 0.5),
			Vector3(span, 0.36, south - north + 2.4), earth)
		slab.set_meta("packed_earth", true)
		block.call(Vector3(mid_x, y - 0.02, (north + south) * 0.5),
			Vector3(span, 0.04, south - north + 1.6), earth_dark)
		# The wall line, at the section's own depth.
		block.call(Vector3(mid_x, section.ceiling * 0.5 + y, north - 0.9),
			Vector3(span, section.ceiling, 0.9), stone)
		# The roof over the back of the section: above the wall line, so it closes
		# the top of the frame without standing between the camera and the fight.
		block.call(Vector3(mid_x, section.ceiling + y, north * 0.5),
			Vector3(span, 0.4, absf(north) * 2.0), earth_dark)
