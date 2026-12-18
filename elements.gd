class_name Elements
extends RefCounted

## The five elements of the Huntix world, as data. This table is the one place
## that names an element, picks the colour it glows on the road and names the
## lasting status its hits leave. Ground zones, projectiles and auras read their
## element from here so a flame is the same orange everywhere.
##
## Shadow is Dabik's element, flame is Vesol's, lightning is Sereisa's and
## thunder is Benzu's. Void is the Shadow Core's own element and leaves no
## status. The statuses are carried for the hit layer: no world zone applies one
## yet.

const SHADOW := &"shadow"
const FLAME := &"flame"
const LIGHTNING := &"lightning"
const THUNDER := &"thunder"
const VOID := &"void"

## `name` is the label a player reads, `color` the accent the element glows,
## `hot` the bright tone of its sparks, `soft` the deep tone they fade from and
## `status` the lasting effect a hit of that element leaves, empty when the
## element leaves none. `Fx` builds every particle colour from `hot`, `color`
## and `soft`.
const TABLE := {
	SHADOW: {"name": "Shadow", "color": Color(0.55, 0.28, 1.0), "hot": Color(0.89, 0.76, 1.0), "soft": Color(0.49, 0.23, 1.0), "status": &"bleed"},
	FLAME: {"name": "Flame", "color": Color(1.0, 0.38, 0.12), "hot": Color(1.0, 0.86, 0.52), "soft": Color(0.78, 0.24, 0.08), "status": &"burn"},
	LIGHTNING: {"name": "Lightning", "color": Color(0.55, 0.92, 1.0), "hot": Color(0.9, 0.98, 1.0), "soft": Color(0.22, 0.55, 0.95), "status": &"slow"},
	THUNDER: {"name": "Thunder", "color": Color(1.0, 0.8, 0.3), "hot": Color(1.0, 0.95, 0.74), "soft": Color(0.82, 0.52, 0.12), "status": &"stun"},
	VOID: {"name": "Void", "color": Color(0.74, 0.44, 1.0), "hot": Color(0.93, 0.85, 1.0), "soft": Color(0.4, 0.16, 0.62), "status": &""},
}


## True when `id` is one of the five elements.
static func exists(id: StringName) -> bool:
	return TABLE.has(id)


## Every element id, in table order.
static func ids() -> Array:
	return TABLE.keys()


## Player-facing name of `id`, or the empty string for an unknown element.
static func name_of(id: StringName) -> String:
	if not TABLE.has(id):
		return ""
	return str(TABLE[id]["name"])


## Accent colour of `id`. Unknown elements read as white.
static func color_of(id: StringName) -> Color:
	if not TABLE.has(id):
		return Color.WHITE
	return Color(TABLE[id]["color"])


## Bright spark tone of `id`. Unknown elements read as white.
static func hot_of(id: StringName) -> Color:
	if not TABLE.has(id):
		return Color.WHITE
	return Color(TABLE[id]["hot"])


## Deep tone of `id` that its particles fade through. Unknown elements read as
## mid grey.
static func soft_of(id: StringName) -> Color:
	if not TABLE.has(id):
		return Color(0.5, 0.5, 0.5)
	return Color(TABLE[id]["soft"])


## Lasting status a hit of `id` leaves, or `&""` when it leaves none or the
## element is unknown.
static func status_of(id: StringName) -> StringName:
	if not TABLE.has(id):
		return &""
	return StringName(TABLE[id]["status"])
